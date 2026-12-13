import { test } from 'node:test';
import assert from 'node:assert/strict';
import { verifySources } from './sources.mjs';

test('reconstrói o versículo a partir do banco e ignora texto alterado', async () => {
  const body = { verses: [{ editionId: 'ed', bookId: 'John', chapter: 3, number: 16, reference: 'Falsa', text: 'Texto forjado' }] };
  const fetcher = async (url) => {
    const table = url.pathname.split('/').pop();
    const rows = table === 'bible_verses' ? [{ verse_text: 'Texto verdadeiro' }] : table === 'bible_books' ? [{ name: 'João' }] : [{ title: 'Edição real' }];
    return Response.json(rows);
  };
  const result = await verifySources(body, { url: 'https://example.org', key: 'publica', fetcher });
  assert.deepEqual(result.verses, [{ reference: 'João 3,16 (Edição real)', text: 'Texto verdadeiro' }]);
});

test('remove referências inexistentes ou inválidas', async () => {
  const result = await verifySources({ verses: [{ editionId: 'ed', bookId: 'John', chapter: 3, number: 16 }, { editionId: 'a,b', bookId: 'John', chapter: 3, number: 16 }] }, { url: 'https://example.org', key: 'publica', fetcher: async () => Response.json([]) });
  assert.deepEqual(result.verses, []);
});
