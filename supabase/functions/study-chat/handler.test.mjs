import { test } from 'node:test';
import assert from 'node:assert/strict';
import { handleStudyChat } from './handler.mjs';

const options = { apiKey: 'test-key', model: 'test-model', reserve: async () => true, verify: async (body) => body };
const request = (body) => new Request('http://localhost', { method: 'POST', body: JSON.stringify(body) });

const semVerificacao = 'Não foram encontrados trechos para verificar esta resposta.\n\n';
const answering = { ...options, fetcher: async () => Response.json({ candidates: [{ content: { parts: [{ text: 'Explicação geral.' }] } }] }) };

test('avisa quando responde sem texto das fontes', async () => {
  const response = await handleStudyChat(request({ question: 'O que é a fé?', topics: [{ title: 'Fé', range: '§ 1' }] }), answering);
  assert.equal(response.status, 200);
  assert.equal((await response.json()).answer, `${semVerificacao}Explicação geral.`);
});

test('envia fontes ao Gemini e recebe a resposta', async () => {
  let sent;
  const response = await handleStudyChat(request({ question: 'O que é a fé?', verses: [{ reference: 'João 3,16', text: 'Um texto bíblico.' }] }), {
    ...options,
    fetcher: async (url, init) => {
      sent = JSON.parse(init.body);
      assert.equal(init.headers['x-goog-api-key'], 'test-key');
      return Response.json({ candidates: [{ content: { parts: [{ text: 'Uma resposta com referência.' }] } }] });
    },
  });
  assert.equal(response.status, 200);
  assert.equal((await response.json()).answer, 'Uma resposta com referência.');
  assert.match(sent.contents[0].parts[0].text, /João 3,16/);
});

test('retorna mensagem própria quando a cota acaba', async () => {
  const response = await handleStudyChat(request({ question: 'Qual?', verses: [{ reference: 'Jo 3,16', text: 'Texto' }] }), { ...options, fetcher: async () => new Response('', { status: 429 }) });
  assert.equal(response.status, 429);
});

test('bloqueia quando o limite diário é atingido', async () => {
  const response = await handleStudyChat(request({ question: 'Qual?', verses: [{ reference: 'Jo 3,16', text: 'Texto' }] }), { ...options, reserve: async () => false });
  assert.equal(response.status, 429);
});

test('não conta textos vazios como fonte', async () => {
  const response = await handleStudyChat(request({ question: 'O que é fé?', verses: [{ reference: 'Jo 3,16', text: '  ' }] }), answering);
  assert.equal((await response.json()).answer, `${semVerificacao}Explicação geral.`);
});
