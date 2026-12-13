import { test } from 'node:test';
import assert from 'node:assert/strict';
import { fallbackPlan, retrieveSources } from './retrieval.mjs';

const edition = { id: 'ed', title: 'Edição', books: [{ book_code: 'Gen', name: 'Gênesis', testament: 'old' }, { book_code: 'Matt', name: 'Mateus', testament: 'new' }] };
const verse = (book_code, verse_number, verse_text) => ({ book_code, chapter_number: 18, verse_number, verse_text });

function database(handle) {
  return { url: 'https://example.org', key: 'publica', fetcher: async (url) => Response.json(handle(url.pathname.split('/').pop(), url.searchParams)) };
}

test('monta a passagem, ordena por termos e não repete versículos', async () => {
  const db = database((table, params) => {
    if (table !== 'bible_verses') return [];
    if (params.get('chapter_number')) return [verse('Matt', 21, 'Senhor, quantas vezes'), verse('Matt', 22, 'até setenta vezes sete')];
    const common = [verse('Gen', 1, 'perdoar'), verse('Matt', 22, 'perdoar'), verse('Matt', 35, 'perdoar ofensas')];
    return params.get('verse_text') === 'imatch.\\yperdo' ? common : [verse('Matt', 35, 'perdoar ofensas')];
  });
  const result = await retrieveSources({ passages: [{ book: 'Matt', chapter: 18, verseStart: 21, verseEnd: 22 }, { book: 'Falso', chapter: 1 }], terms: ['perdo', 'ofensas'] }, edition, db);
  assert.deepEqual(result.map(item => item.reference), ['Mateus 18,21-22 (Edição)', 'Mateus 18,35 (Edição)', 'Gênesis 18,1 (Edição)']);
  assert.equal(result[0].text, '21 Senhor, quantas vezes 22 até setenta vezes sete');
});

test('prioriza a questão do catecismo que trata do assunto', async () => {
  const entry = (entry_number, question_text) => ({ section_code: 'a', entry_number, question_text, body_text: 'A fé é…' });
  const db = database((table, params) => {
    if (table === 'text_editions') return [{ id: 'pio', title: 'São Pio X' }];
    return table === 'catechism_entries' && params.get('or') ? [entry(1, 'Outra coisa?'), entry(2, 'Que é a fé?')] : [];
  });
  const result = await retrieveSources({ terms: ['fé'] }, edition, db);
  assert.deepEqual(result.map(item => item.reference), ['São Pio X, questão 2', 'São Pio X, questão 1']);
});

test('não envia ao banco termos com símbolos', async () => {
  const patterns = [];
  const db = database((table, params) => { if (params.get('verse_text')) patterns.push(params.get('verse_text')); return []; });
  await retrieveSources({ terms: ['a.*|(b', 'paz'] }, edition, db);
  assert.deepEqual(patterns, ['imatch.\\ypaz\\y']);
});

test('plano reserva mantém palavras curtas importantes', () => {
  assert.deepEqual(fallbackPlan('O que é a fé e a paz?').terms, ['fé', 'paz']);
});
