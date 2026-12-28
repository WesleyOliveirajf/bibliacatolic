import assert from 'node:assert/strict';
import { test } from 'node:test';
import { gospelFromLiturgy, handleDailyReflection } from './handler.mjs';

const today = () => '2026-12-13';
const gospel = { reference: 'Jo 1,6-8', text: 'Houve um homem enviado por Deus. Ele veio como testemunha da luz.' };

function request(body) {
  return new Request('http://localhost', { method: 'POST', body: JSON.stringify(body ?? {}) });
}

test('reconhece o evangelho na resposta da liturgia', () => {
  const found = gospelFromLiturgy({
    leituras: { evangelho: [{ referencia: 'Mt 1', texto: 'No princípio.' }] },
  });
  assert.equal(found.reference, 'Mt 1');
  assert.equal(found.text, 'No princípio.');
});

async function sha256(text) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((byte) => byte.toString(16).padStart(2, '0')).join('');
}

test('devolve a reflexão guardada quando o evangelho não mudou', async () => {
  let called = false;
  const hash = await sha256(`${gospel.reference}\n${gospel.text}`);
  const response = await handleDailyReflection(request({ date: '2026-12-13' }), {
    apiKey: 'key',
    model: 'test-model',
    today,
    loadGospel: async () => gospel,
    loadCached: async () => ({
      hash,
      payload: { title: 'Antiga' },
    }),
    save: async () => {},
    fetcher: async () => {
      called = true;
      return Response.json({});
    },
  });
  assert.equal(called, false);
  assert.equal(response.status, 200);
});

test('gera e guarda quando o evangelho é novo', async () => {
  let stored;
  const response = await handleDailyReflection(request({ date: '2026-12-13' }), {
    apiKey: 'key',
    model: 'test-model',
    today,
    loadGospel: async () => gospel,
    loadCached: async () => null,
    save: async (date, hash, payload) => {
      stored = { date, hash, payload };
    },
    fetcher: async (_url, init) => {
      assert.equal(init.headers['x-goog-api-key'], 'key');
      assert.match(init.body, /testemunha da luz/);
      return Response.json({
        candidates: [{
          content: {
            parts: [{
              text: JSON.stringify({
                title: 'Testemunha da luz',
                anchorExcerpt: 'Esta frase não está no texto.',
                body: 'O Evangelho apresenta um homem enviado para testemunhar a luz.\n\nA luz não é dele: ele aponta para quem o enviou.',
                supportingQuote: 'Ele veio como testemunha da luz.',
                meditationQuestion: 'A quem a sua vida aponta hoje?',
                closingPrayer: 'Senhor, fazei-nos testemunhas da vossa luz.',
              }),
            }],
          },
        }],
      });
    },
  });
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.cached, false);
  assert.equal(body.reflection.anchorExcerpt, 'Houve um homem enviado por Deus.');
  assert.equal(body.reflection.supportingQuote, 'Ele veio como testemunha da luz.');
  assert.equal(body.reflection.anchorReference, 'Jo 1,6-8');
  assert.equal(stored.date, '2026-12-13');
  assert.equal(stored.payload.title, 'Testemunha da luz');
});

test('não gera para uma data distante', async () => {
  const response = await handleDailyReflection(request({ date: '2020-01-01' }), {
    apiKey: 'key',
    model: 'test-model',
    today,
    loadGospel: async () => gospel,
    loadCached: async () => null,
    save: async () => {},
  });
  assert.equal(response.status, 400);
});

const answer = () =>
  new Response(
    JSON.stringify({
      candidates: [{ content: { parts: [{ text: JSON.stringify({
        title: 'Testemunha da luz',
        body: 'Primeiro parágrafo da meditação.\n\nSegundo parágrafo da meditação.',
        meditationQuestion: 'Onde posso testemunhar hoje?',
        closingPrayer: 'Senhor, fazei-nos testemunhas.',
      }) }] } }],
    }),
  );

const generation = (fetcher) => ({
  apiKey: 'key',
  model: 'test-model',
  today,
  loadGospel: async () => gospel,
  loadCached: async () => null,
  save: async () => {},
  fetcher,
  wait: async () => {},
});

test('reserva tokens para o modelo pensar e ainda escrever', async () => {
  let limit;
  await handleDailyReflection(request({}), generation(async (_url, options) => {
    limit = JSON.parse(options.body).generationConfig.maxOutputTokens;
    return answer();
  }));
  assert.ok(limit >= 8192, `limite baixo: ${limit}`);
});

test('tenta de novo quando o Gemini está sobrecarregado', async () => {
  let calls = 0;
  const response = await handleDailyReflection(request({}), generation(async () => {
    calls += 1;
    return calls === 1 ? new Response('', { status: 503 }) : answer();
  }));
  assert.equal(response.status, 200);
  assert.equal(calls, 2);
});

test('desiste depois de três respostas de sobrecarga', async () => {
  let calls = 0;
  const response = await handleDailyReflection(request({}), generation(async () => {
    calls += 1;
    return new Response('', { status: 503 });
  }));
  assert.equal(response.status, 502);
  assert.equal(calls, 3);
});

test('pede pouco raciocínio para responder dentro do prazo', async () => {
  let config;
  await handleDailyReflection(request({}), generation(async (_url, options) => {
    config = JSON.parse(options.body).generationConfig;
    return answer();
  }));
  assert.equal(config.thinkingConfig.thinkingLevel, 'low');
});

test('repete sem o ajuste quando o modelo não aceita o nível de raciocínio', async () => {
  const configs = [];
  const response = await handleDailyReflection(request({}), generation(async (_url, options) => {
    configs.push(JSON.parse(options.body).generationConfig);
    return configs.length === 1 ? new Response('', { status: 400 }) : answer();
  }));
  assert.equal(response.status, 200);
  assert.equal(configs.length, 2);
  assert.equal(configs[1].thinkingConfig, undefined);
});

test('informa quando a IA estoura o prazo', async () => {
  const response = await handleDailyReflection(request({}), generation(async () => {
    throw new DOMException('tempo esgotado', 'TimeoutError');
  }));
  assert.equal(response.status, 502);
  assert.equal((await response.json()).reason, 'TimeoutError');
});
