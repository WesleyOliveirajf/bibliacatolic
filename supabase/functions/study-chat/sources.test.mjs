import { test } from 'node:test';
import assert from 'node:assert/strict';
import { verifySources } from './sources.mjs';

test('reconstrói o versículo a partir do banco e ignora texto alterado', async () => {
  const body = { verses: [{ editionId: 'ed', bookId: 'John', chapter: 3, number: 16, reference: 'Falsa', text: 'Texto forjado' }] };
  const fetcher = async (url) => {
    const table = url.pathname.split('/').pop();
    const rows = table === 'bible_verses'
      ? [{ edition_id: 'ed', book_code: 'John', chapter_number: 3, verse_number: 16, verse_text: 'Texto verdadeiro' }]
      : table === 'bible_books' ? [{ edition_id: 'ed', book_code: 'John', name: 'João' }]
      : [{ id: 'ed', title: 'Edição real', content_kind: 'bible' }];
    return Response.json(rows);
  };
  const result = await verifySources(body, { url: 'https://example.org', key: 'publica', fetcher });
  assert.deepEqual(result.verses, [{ reference: 'João 3,16 (Edição real)', text: 'Texto verdadeiro' }]);
});

test('remove referências inexistentes ou inválidas', async () => {
  const result = await verifySources({ verses: [{ editionId: 'ed', bookId: 'John', chapter: 3, number: 16 }, { editionId: 'a,b', bookId: 'John', chapter: 3, number: 16 }] }, { url: 'https://example.org', key: 'publica', fetcher: async () => Response.json([]) });
  assert.deepEqual(result.verses, []);
});

test('valida 8 versículos e 8 entradas com apenas 4 consultas em paralelo', async () => {
  const calls = [];
  const pending = [];
  const verses = Array.from({ length: 8 }, (_, i) => ({ editionId: 'ed', bookId: 'John', chapter: 3, number: i + 1 }));
  const catechismEntries = Array.from({ length: 8 }, (_, i) => ({ editionId: 'pio', section: 'a', number: i + 1, text: 'Forjado' }));
  const rows = {
    bible_verses: verses.map(item => ({ edition_id: item.editionId, book_code: item.bookId, chapter_number: item.chapter, verse_number: item.number, verse_text: `Versículo ${item.number}` })).reverse(),
    bible_books: [{ edition_id: 'ed', book_code: 'John', name: 'João' }],
    catechism_entries: catechismEntries.map(item => ({ edition_id: item.editionId, section_code: item.section, entry_number: item.number, question_text: 'Pergunta', body_text: `Resposta ${item.number}` })).reverse(),
    text_editions: [{ id: 'ed', title: 'Bíblia', content_kind: 'bible' }, { id: 'pio', title: 'Pio X', content_kind: 'catechism' }],
  };
  const promise = verifySources({ verses, catechismEntries }, {
    url: 'https://example.org', key: 'publica',
    fetcher: (url) => {
      calls.push(url);
      return new Promise(resolve => pending.push(() => resolve(Response.json(rows[url.pathname.split('/').pop()]))));
    },
  });
  assert.equal(calls.length, 4, 'todas as consultas começam antes da primeira resposta');
  pending.forEach(resolve => resolve());
  const result = await promise;
  assert.deepEqual(result.verses.map(item => item.text), verses.map(item => `Versículo ${item.number}`));
  assert.deepEqual(result.catechismEntries.map(item => item.text), catechismEntries.map(item => `Resposta ${item.number}`));
  const books = calls.find(url => url.pathname.endsWith('/bible_books'));
  assert.equal(books.searchParams.get('limit'), '1');
  assert.equal(books.searchParams.get('or'), '(and(edition_id.eq.ed,book_code.eq.John))');
  const editions = calls.find(url => url.pathname.endsWith('/text_editions'));
  assert.equal(editions.searchParams.get('id'), 'in.(ed,pio)');
  assert.equal(editions.searchParams.get('text_available'), 'eq.true');
});

test('filtros mantêm as tuplas completas e respeitam o limite de 40 versículos', async () => {
  const calls = [];
  await verifySources({ verses: [
    { editionId: 'ed1', bookId: 'John', chapter: 3, number: 16 },
    { editionId: 'ed2', bookId: 'Mark', chapter: 1, number: 2 },
    ...Array.from({ length: 38 }, () => ({ editionId: 'ed1', bookId: 'John', chapter: 3, number: 16 })),
    { editionId: 'fora', bookId: 'Luke', chapter: 1, number: 1 },
  ] }, {
    url: 'https://example.org', key: 'publica',
    fetcher: async url => { calls.push(url); return Response.json([]); },
  });
  assert.equal(calls.length, 3);
  const texts = calls.find(url => url.pathname.endsWith('/bible_verses'));
  assert.equal(texts.searchParams.get('or'), '(and(edition_id.eq.ed1,book_code.eq.John,chapter_number.eq.3,verse_number.eq.16),and(edition_id.eq.ed2,book_code.eq.Mark,chapter_number.eq.1,verse_number.eq.2))');
  assert.equal(texts.searchParams.get('limit'), '2');
  assert.ok(calls.every(url => !url.toString().includes('fora')));
});

test('entradas inválidas não disparam consultas nem entram nos filtros', async () => {
  let calls = 0;
  const result = await verifySources({ verses: [null,
    { editionId: 'ed),id.neq.x', bookId: 'John', chapter: 3, number: 16 },
    { editionId: 'ed', bookId: 'John', chapter: 0, number: 16 },
    { editionId: 'ed', bookId: 'John', chapter: 3, number: Number.MAX_SAFE_INTEGER + 1 },
  ], catechismEntries: [{ editionId: 'pio', section: 'a,b', number: 1 }], topics: ['forjado'] }, {
    url: 'https://example.org', key: 'publica',
    fetcher: async () => { calls++; return Response.json([]); },
  });
  assert.equal(calls, 0);
  assert.deepEqual(result.verses, []);
  assert.deepEqual(result.catechismEntries, []);
  assert.deepEqual(result.topics, []);
});

test('não mistura fontes de edições, livros, capítulos ou seções diferentes', async () => {
  const rows = {
    bible_verses: [
      { edition_id: 'outra', book_code: 'John', chapter_number: 3, verse_number: 16, verse_text: 'Outra edição' },
      { edition_id: 'ed', book_code: 'Mark', chapter_number: 3, verse_number: 16, verse_text: 'Outro livro' },
      { edition_id: 'ed', book_code: 'John', chapter_number: 4, verse_number: 16, verse_text: 'Outro capítulo' },
    ],
    bible_books: [{ edition_id: 'ed', book_code: 'John', name: 'João' }],
    catechism_entries: [{ edition_id: 'pio', section_code: 'outra', entry_number: 1, body_text: 'Outra seção' }],
    text_editions: [{ id: 'ed', title: 'Bíblia', content_kind: 'bible' }, { id: 'pio', title: 'Pio X', content_kind: 'catechism' }],
  };
  const result = await verifySources({ verses: [{ editionId: 'ed', bookId: 'John', chapter: 3, number: 16 }], catechismEntries: [{ editionId: 'pio', section: 'a', number: 1 }] }, {
    url: 'https://example.org', key: 'publica',
    fetcher: async url => Response.json(rows[url.pathname.split('/').pop()]),
  });
  assert.deepEqual(result.verses, []);
  assert.deepEqual(result.catechismEntries, []);
});

test('exige o tipo correto da edição para validar a fonte', async () => {
  const result = await verifySources({ verses: [{ editionId: 'ed', bookId: 'John', chapter: 3, number: 16 }] }, {
    url: 'https://example.org', key: 'publica',
    fetcher: async url => Response.json(url.pathname.endsWith('/bible_verses')
      ? [{ edition_id: 'ed', book_code: 'John', chapter_number: 3, verse_number: 16, verse_text: 'Texto' }]
      : url.pathname.endsWith('/bible_books') ? [{ edition_id: 'ed', book_code: 'John', name: 'João' }]
      : [{ id: 'ed', title: 'Catecismo', content_kind: 'catechism' }]),
  });
  assert.deepEqual(result.verses, []);
});

test('falha de consulta ou resposta inválida impede validar fontes', async () => {
  const body = { catechismEntries: [{ editionId: 'pio', section: 'a', number: 1 }] };
  for (const response of [() => new Response('', { status: 503 }), () => Response.json({ erro: true })]) {
    await assert.rejects(verifySources(body, { url: 'https://example.org', key: 'publica', fetcher: async () => response() }));
  }
});

test('recusa passagem incompleta quando todos os versículos são exigidos', async () => {
  const fetcher = async (url) => {
    const table = url.pathname.split('/').pop();
    return Response.json(table === 'bible_verses'
      ? [{ edition_id: 'ed', book_code: 'John', chapter_number: 3, verse_number: 16, verse_text: 'Texto' }]
      : table === 'bible_books' ? [{ edition_id: 'ed', book_code: 'John', name: 'João' }]
      : [{ id: 'ed', title: 'Edição', content_kind: 'bible' }]);
  };
  const verse = number => ({ editionId: 'ed', bookId: 'John', chapter: 3, number });
  const config = { url: 'https://example.org', key: 'publica', fetcher };
  await assert.rejects(verifySources({ requireAllVerses: true, verses: [verse(16), verse(17)] }, config), /incompleta/);
  await assert.rejects(verifySources({ requireAllVerses: true, verses: [] }, config), /incompleta/);
  const result = await verifySources({ requireAllVerses: true, verses: [verse(16)] }, config);
  assert.equal(result.verses.length, 1);
});
