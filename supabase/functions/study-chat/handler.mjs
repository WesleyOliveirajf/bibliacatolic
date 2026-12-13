import { answerQuestion, planSearch, QuotaError } from './gemini.mjs';
import { fallbackPlan } from './retrieval.mjs';

const cors = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, apikey, content-type, x-client-info',
  'access-control-allow-methods': 'POST, OPTIONS',
  'content-type': 'application/json; charset=utf-8',
};

function json(status, data) {
  return new Response(JSON.stringify(data), { status, headers: cors });
}

export async function handleStudyChat(request, { apiKey, model, reserve, loadEdition, retrieve, fetcher = fetch }) {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
  if (request.method !== 'POST') return json(405, { error: 'Método não permitido.' });
  if (!apiKey || !model || !/^[a-zA-Z0-9._-]+$/.test(model)) {
    return json(503, { error: 'Assistente ainda não configurado.' });
  }

  let body;
  try {
    const raw = await request.text();
    if (new TextEncoder().encode(raw).length > 40000) return json(413, { error: 'Pergunta ou fontes muito grandes.' });
    body = JSON.parse(raw);
  } catch {
    return json(400, { error: 'Pedido inválido.' });
  }
  if (!body || typeof body !== 'object' || typeof body.question !== 'string' || !body.question.trim() || body.question.length > 600) {
    return json(400, { error: 'Informe uma pergunta de até 600 caracteres.' });
  }

  const question = body.question.trim();

  // O limite é reservado antes, pois o planejamento da busca já consome a IA.
  if (typeof reserve !== 'function') return json(503, { error: 'Limite de uso indisponível.' });
  try {
    if (!await reserve()) return json(429, { error: 'Limite diário de perguntas atingido. Tente novamente amanhã.' });
  } catch {
    return json(503, { error: 'Não foi possível verificar o limite de uso.' });
  }

  const ai = { apiKey, model, fetcher };
  let edition;
  let sources;
  try {
    // Versões antigas do site informam a edição apenas dentro de `verses`.
    edition = await loadEdition(body.editionId ?? body.verses?.[0]?.editionId);
    let plan;
    try {
      plan = await planSearch(question, edition.books, ai);
    } catch (error) {
      if (error instanceof QuotaError) throw error;
      plan = fallbackPlan(question);
    }
    sources = await retrieve(plan, edition);
  } catch (error) {
    if (error instanceof QuotaError) return json(429, { error: 'Limite de uso atingido. Tente novamente mais tarde.' });
    return json(503, { error: 'Não foi possível consultar as fontes. Tente novamente.' });
  }
  if (sources.length === 0) {
    return json(422, { error: 'Não foram encontrados textos suficientes. Tente outra pergunta ou informe uma passagem bíblica.' });
  }

  try {
    const result = await answerQuestion(question, edition.title, sources, ai);
    const answer = typeof result.answer === 'string' ? result.answer.trim() : '';
    if (!answer) return json(502, { error: 'O serviço não retornou uma resposta.' });
    const used = new Set(Array.isArray(result.usedSourceIds) ? result.usedSourceIds : []);
    return json(200, { answer, sources: sources.filter(source => used.has(source.id)).map(source => source.reference) });
  } catch (error) {
    if (error instanceof QuotaError) return json(429, { error: 'Limite de uso atingido. Tente novamente mais tarde.' });
    return json(502, { error: 'Não foi possível consultar o serviço de IA.' });
  }
}
