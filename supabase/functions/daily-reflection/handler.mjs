const cors = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, apikey, content-type, x-client-info',
  'access-control-allow-methods': 'POST, OPTIONS',
  'content-type': 'application/json; charset=utf-8',
};

const instruction = `Você escreve a reflexão diária de um site católico, em português do Brasil.
A meditação parte somente do Evangelho recebido. Não use outras leituras nem conhecimento externo.
Não invente citações, versículos, números do Catecismo ou ensinamentos que não estejam nesse texto.
O trecho-âncora e a citação de apoio devem ser cópias literais de frases do Evangelho.
Responda apenas um JSON com:
- title: título curto
- anchorExcerpt: frase literal do Evangelho, até 280 caracteres
- body: dois parágrafos separados por \\n\\n, tom meditativo e fiel ao texto
- supportingQuote: outra frase literal do mesmo Evangelho
- meditationQuestion: uma pergunta concreta para o dia
- closingPrayer: oração curta em primeira pessoa do plural`;

function json(status, data) {
  return new Response(JSON.stringify(data), { status, headers: cors });
}

function saoPauloToday(now = new Date()) {
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Sao_Paulo' }).format(now);
}

function nearToday(date, today) {
  const day = Date.parse(`${date}T12:00:00Z`);
  const current = Date.parse(`${today}T12:00:00Z`);
  return Number.isFinite(day) && Math.abs(day - current) <= 86_400_000;
}

export function gospelFromLiturgy(payload) {
  const items = payload?.leituras?.evangelho;
  if (!Array.isArray(items)) return null;
  const parts = items
    .filter((item) => item && typeof item.texto === 'string' && item.texto.trim())
    .map((item) => ({
      reference: String(item.referencia ?? '').trim(),
      text: String(item.texto).trim(),
    }));
  if (parts.length === 0) return null;
  return {
    reference: parts.map((part) => part.reference).filter(Boolean).join('; ').slice(0, 300),
    text: parts.map((part) => part.text).join('\n\n').slice(0, 12000),
  };
}

function normalize(value) {
  return value
    .toLowerCase()
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

function isLiteralExcerpt(gospel, excerpt) {
  const quote = normalize(excerpt);
  return quote.length >= 12 && normalize(gospel).includes(quote);
}

function sentences(text) {
  return text
    .split(/(?<=[.!?])\s+/)
    .map((part) => part.trim())
    .filter((part) => part.length >= 20);
}

async function sha256(text) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((byte) => byte.toString(16).padStart(2, '0')).join('');
}

function parseModelJson(raw) {
  const cleaned = raw.trim().replace(/^```json\s*/i, '').replace(/```$/, '').trim();
  const data = JSON.parse(cleaned);
  if (!data || typeof data !== 'object') return null;
  for (const field of ['title', 'body', 'meditationQuestion', 'closingPrayer']) {
    if (typeof data[field] !== 'string' || data[field].trim().length < 8) return null;
  }
  return data;
}

export async function handleDailyReflection(request, {
  apiKey,
  model,
  today = saoPauloToday,
  loadGospel,
  loadCached,
  save,
  fetcher = fetch,
  wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms)),
}) {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
  if (request.method !== 'POST') return json(405, { error: 'Método não permitido.' });
  if (!apiKey || !model || !/^[a-zA-Z0-9._-]+$/.test(model)) {
    return json(503, { error: 'Reflexão ainda não configurada.' });
  }

  let body = {};
  if (request.headers.get('content-length') !== '0') {
    try {
      const raw = await request.text();
      body = raw.trim() ? JSON.parse(raw) : {};
    } catch {
      return json(400, { error: 'Pedido inválido.' });
    }
  }
  const current = today();
  const date = typeof body.date === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(body.date) ? body.date : current;
  if (!nearToday(date, current)) return json(400, { error: 'A reflexão acompanha o Evangelho de hoje.' });

  let gospel;
  try {
    gospel = await loadGospel(date);
  } catch {
    return json(503, { error: 'Não foi possível consultar o Evangelho do dia.' });
  }
  if (!gospel?.text) return json(404, { error: 'Evangelho do dia indisponível.' });

  const hash = await sha256(`${gospel.reference}\n${gospel.text}`);
  try {
    const cached = await loadCached(date);
    if (cached?.hash === hash && cached.payload) {
      return json(200, { cached: true, reflection: cached.payload });
    }
  } catch {
    return json(503, { error: 'Não foi possível consultar a reflexão guardada.' });
  }

  let generated;
  let diagnostic;
  try {
    // O Gemini responde 503 quando está sobrecarregado; costuma passar em segundos.
    let response;
    // Sem limite, o raciocínio do modelo passa do prazo da chamada.
    let thinkingConfig = { thinkingLevel: 'low' };
    for (let attempt = 1; ; attempt += 1) {
      response = await fetcher(
        `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
        {
          method: 'POST',
          headers: { 'content-type': 'application/json', 'x-goog-api-key': apiKey },
          body: JSON.stringify({
            systemInstruction: { parts: [{ text: instruction }] },
            contents: [{ role: 'user', parts: [{ text: JSON.stringify({ date, reference: gospel.reference, gospel: gospel.text }) }] }],
            generationConfig: { maxOutputTokens: 8192, temperature: 0.4, responseMimeType: 'application/json', thinkingConfig },
          }),
          signal: AbortSignal.timeout(50000),
        },
      );
      // Modelos que não conhecem o nível de raciocínio respondem 400.
      if (response.status === 400 && thinkingConfig) {
        thinkingConfig = undefined;
        attempt -= 1;
        continue;
      }
      if (response.status !== 503 || attempt === 3) break;
      await wait(attempt * 2000);
    }
    if (response.status === 429) return json(429, { error: 'Limite de uso atingido. Tente novamente mais tarde.' });
    if (!response.ok) {
      console.error('Reflexão: Gemini respondeu', response.status);
      return json(502, { error: 'O serviço de IA está indisponível.', upstreamStatus: response.status });
    }
    const data = await response.json();
    const candidate = data.candidates?.[0];
    diagnostic = { finishReason: candidate?.finishReason, usage: data.usageMetadata };
    const parts = candidate?.content?.parts;
    const answer = Array.isArray(parts) ? parts.filter((part) => typeof part.text === 'string').map((part) => part.text).join('').trim() : '';
    generated = answer ? parseModelJson(answer) : null;
  } catch (error) {
    console.error('Reflexão: falha na IA', error?.message, diagnostic);
    return json(502, { error: 'Não foi possível consultar o serviço de IA.', reason: error?.name, diagnostic });
  }
  if (!generated) return json(502, { error: 'A reflexão não veio num formato utilizável.', diagnostic });

  const fallback = sentences(gospel.text);
  const anchor = isLiteralExcerpt(gospel.text, generated.anchorExcerpt ?? '')
    ? generated.anchorExcerpt.trim().slice(0, 280)
    : (fallback[0] ?? gospel.text).slice(0, 280);
  const support = isLiteralExcerpt(gospel.text, generated.supportingQuote ?? '')
    ? generated.supportingQuote.trim().slice(0, 280)
    : (fallback[1] ?? anchor).slice(0, 280);
  const reflection = {
    id: `reflection-${date}`,
    title: generated.title.trim().slice(0, 120),
    anchorReference: gospel.reference || 'Evangelho do dia',
    anchorExcerpt: anchor,
    body: generated.body.trim().slice(0, 2500),
    supportingQuote: support,
    supportingReference: gospel.reference || 'Evangelho do dia',
    meditationQuestion: generated.meditationQuestion.trim().slice(0, 400),
    closingPrayer: generated.closingPrayer.trim().slice(0, 600),
    editorialStatus: 'A partir do Evangelho do dia',
  };

  try {
    await save(date, hash, reflection);
  } catch {
    return json(503, { error: 'A reflexão foi feita, mas não pôde ser guardada.' });
  }
  return json(200, { cached: false, reflection });
}
