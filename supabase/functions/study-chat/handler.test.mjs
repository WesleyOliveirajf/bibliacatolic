import { test } from 'node:test';
import assert from 'node:assert/strict';
import { handleStudyChat } from './handler.mjs';

const edition = { id: 'ed', title: 'Edição', books: [{ book_code: 'John', name: 'João' }] };
const sources = [{ id: 'B1', reference: 'João 3,16 (Edição)', text: 'Um texto.' }, { id: 'B2', reference: 'João 1,1 (Edição)', text: 'Outro.' }];
const options = { apiKey: 'test-key', model: 'test-model', reserve: async () => true, loadEdition: async () => edition, retrieve: async () => sources };
const request = (body) => new Request('http://localhost', { method: 'POST', body: JSON.stringify(body) });
const gemini = (data) => Response.json({ candidates: [{ content: { parts: [{ text: JSON.stringify(data) }] } }] });
const plan = { passages: [{ book: 'John', chapter: 3, verseStart: 16 }], terms: ['amor'], catechismNumbers: [] };

test('planeja a busca, responde e devolve só as fontes usadas', async () => {
  const sent = [];
  let received;
  const response = await handleStudyChat(request({ question: 'O que é a fé?', editionId: 'ed' }), {
    ...options,
    retrieve: async (value) => { received = value; return sources; },
    fetcher: async (url, init) => {
      assert.equal(init.headers['x-goog-api-key'], 'test-key');
      sent.push(JSON.parse(init.body));
      return gemini(sent.length === 1 ? plan : { answer: 'Resposta.', usedSourceIds: ['B1', 'X9'] });
    },
  });
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { answer: 'Resposta.', sources: ['João 3,16 (Edição)'] });
  assert.deepEqual(received, plan);
  assert.match(sent[1].contents[0].parts[0].text, /Um texto/);
});

test('usa as palavras da pergunta quando o planejamento falha', async () => {
  let calls = 0;
  let received;
  const response = await handleStudyChat(request({ question: 'O que é a fé?' }), {
    ...options,
    retrieve: async (value) => { received = value; return sources; },
    fetcher: async () => ++calls === 1 ? new Response('', { status: 500 }) : gemini({ answer: 'Resposta.', usedSourceIds: [] }),
  });
  assert.equal(response.status, 200);
  assert.deepEqual(received.terms, ['fé']);
});

test('avisa quando não há fontes', async () => {
  const response = await handleStudyChat(request({ question: 'Qual?' }), { ...options, retrieve: async () => [], fetcher: async () => gemini(plan) });
  assert.equal(response.status, 422);
});

test('retorna mensagem própria quando a cota acaba', async () => {
  const response = await handleStudyChat(request({ question: 'Qual?' }), { ...options, fetcher: async () => new Response('', { status: 429 }) });
  assert.equal(response.status, 429);
});

test('bloqueia sem chamar a IA quando o limite diário é atingido', async () => {
  const response = await handleStudyChat(request({ question: 'Qual?' }), { ...options, reserve: async () => false, fetcher: async () => assert.fail('não deveria chamar') });
  assert.equal(response.status, 429);
});
