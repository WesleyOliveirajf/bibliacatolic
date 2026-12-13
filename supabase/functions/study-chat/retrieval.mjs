// Busca as fontes no banco. Nenhum texto vindo do navegador (ou da IA) é usado
// como prova: a IA só indica onde procurar.

const DEFAULT_EDITION = 'blivre-n4';
const MAX_PASSAGES = 6;
const MAX_PASSAGE_VERSES = 40;
const MAX_KEYWORD_VERSES = 10;
const MAX_CATECHISM = 8;

const STOP_WORDS = new Set(
  'como com das dos ela ele elas eles entre essa esse esta este explica explique fale isso mais mas meu minha nas nos onde para pela pelo por porque pode quais qual quando que quem sao são segundo sem ser seu sobre sua tem uma uns bíblia biblia catecismo igreja ensina ensinou disse diz significa'.split(' '),
);

/** Usado quando a etapa de planejamento da IA falha. */
export function fallbackPlan(question) {
  const terms = question.toLowerCase().split(/[^\p{L}]+/u).filter(word => word.length >= 2 && !STOP_WORDS.has(word));
  return { passages: [], terms: terms.filter(word => word.length >= 3 || word === 'fé'), catechismNumbers: [] };
}

function connect({ url, key, fetcher = fetch }) {
  if (!url || !key) throw new Error('Banco não configurado');
  return async function select(table, params) {
    const uri = new URL(`/rest/v1/${table}`, url);
    for (const [name, value] of Object.entries(params)) uri.searchParams.append(name, value);
    const response = await fetcher(uri, { headers: { apikey: key } });
    if (!response.ok) throw new Error('Falha ao consultar fonte');
    const rows = await response.json();
    if (!Array.isArray(rows)) throw new Error('Resposta inválida do banco');
    return rows;
  };
}

/** Edição bíblica escolhida e a lista dos seus livros. */
export async function loadEdition(editionId, database) {
  const select = connect(database);
  const id = typeof editionId === 'string' && /^[\p{L}\p{N}_-]{1,100}$/u.test(editionId) ? editionId : DEFAULT_EDITION;
  const [editions, books] = await Promise.all([
    select('text_editions', { select: 'title', id: `eq.${id}`, content_kind: 'eq.bible', text_available: 'eq.true' }),
    select('bible_books', { select: 'book_code,name,testament', edition_id: `eq.${id}`, order: 'book_order' }),
  ]);
  if (!editions[0]?.title || books.length === 0) throw new Error('Edição indisponível');
  return { id, title: editions[0].title, books };
}

// Só letras: o termo vai para uma expressão regular no banco.
function cleanTerms(terms) {
  const words = (Array.isArray(terms) ? terms : []).filter(term => typeof term === 'string')
    .flatMap(term => term.toLowerCase().split(/[^\p{L}]+/u))
    .filter(word => word.length >= 2 && word.length <= 30);
  return [...new Set(words)].slice(0, 8);
}

// Termos curtos ("fé", "paz") exigem a palavra inteira; os demais, o começo dela.
const pattern = term => term.length <= 3 ? `\\y${term}\\y` : `\\y${term}`;

// Quanto mais raro o termo, mais ele pesa; vários termos no mesmo texto somam.
function rank(results, keyOf, weightOf = () => 1) {
  const found = new Map();
  for (const { term, rows } of results) {
    const rarity = 1 / Math.log(2 + rows.length);
    for (const row of rows) {
      const item = found.get(keyOf(row)) ?? { row, score: 0 };
      item.score += rarity * weightOf(row, term);
      found.set(keyOf(row), item);
    }
  }
  return [...found.values()];
}

async function passageSources(select, edition, passages) {
  const names = new Map(edition.books.map(book => [book.book_code, book.name]));
  const valid = (Array.isArray(passages) ? passages : [])
    .filter(item => item && names.has(item.book) && Number.isInteger(item.chapter) && item.chapter > 0)
    .slice(0, MAX_PASSAGES);
  const sources = await Promise.all(valid.map(async ({ book, chapter, verseStart, verseEnd }) => {
    const params = { select: 'verse_number,verse_text', edition_id: `eq.${edition.id}`, book_code: `eq.${book}`, chapter_number: `eq.${chapter}`, order: 'verse_number', limit: String(MAX_PASSAGE_VERSES) };
    const rows = await (Number.isInteger(verseStart) && verseStart > 0
      ? select('bible_verses', { ...params, and: `(verse_number.gte.${verseStart},verse_number.lte.${Number.isInteger(verseEnd) && verseEnd >= verseStart ? verseEnd : verseStart})` })
      : select('bible_verses', params));
    if (rows.length === 0) return null;
    const first = rows[0].verse_number;
    const last = rows.at(-1).verse_number;
    return {
      reference: `${names.get(book)} ${chapter},${first === last ? first : `${first}-${last}`} (${edition.title})`,
      text: rows.map(row => `${row.verse_number} ${row.verse_text}`).join(' '),
      book, chapter, first, last,
    };
  }));
  return sources.filter(Boolean);
}

async function keywordSources(select, edition, terms, passages) {
  const results = await Promise.all(terms.map(async term => ({
    term,
    rows: await select('bible_verses', { select: 'book_code,chapter_number,verse_number,verse_text', edition_id: `eq.${edition.id}`, verse_text: `imatch.${pattern(term)}`, order: 'book_code,chapter_number,verse_number', limit: '1000' }),
  })));
  const books = new Map(edition.books.map((book, order) => [book.book_code, { ...book, order }]));
  const covered = row => passages.some(item => item.book === row.book_code && item.chapter === row.chapter_number && row.verse_number >= item.first && row.verse_number <= item.last);
  // No empate, o Novo Testamento vem antes.
  const testament = row => books.get(row.book_code).testament === 'new' ? 0 : 1;
  return rank(results, row => `${row.book_code}/${row.chapter_number}/${row.verse_number}`)
    .filter(({ row }) => books.has(row.book_code) && !covered(row))
    .sort((a, b) => b.score - a.score || testament(a.row) - testament(b.row) || books.get(a.row.book_code).order - books.get(b.row.book_code).order || a.row.chapter_number - b.row.chapter_number || a.row.verse_number - b.row.verse_number)
    .slice(0, passages.length > 0 ? MAX_KEYWORD_VERSES / 2 : MAX_KEYWORD_VERSES)
    .map(({ row }) => ({ reference: `${books.get(row.book_code).name} ${row.chapter_number},${row.verse_number} (${edition.title})`, text: row.verse_text }));
}

async function catechismSources(select, terms, numbers) {
  const editions = await select('text_editions', { select: 'id,title', content_kind: 'eq.catechism', text_available: 'eq.true' });
  const wanted = (Array.isArray(numbers) ? numbers : []).filter(number => Number.isInteger(number) && number > 0).slice(0, 4);
  const columns = 'section_code,entry_number,question_text,body_text';
  const perEdition = await Promise.all(editions.map(async edition => {
    const base = { select: columns, edition_id: `eq.${edition.id}`, order: 'entry_number' };
    const [asked, results] = await Promise.all([
      wanted.length ? select('catechism_entries', { ...base, entry_number: `in.(${wanted.join(',')})` }) : [],
      Promise.all(terms.map(async term => ({
        term,
        rows: await select('catechism_entries', { ...base, or: `(question_text.imatch.${pattern(term)},body_text.imatch.${pattern(term)})`, limit: '1000' }),
      }))),
    ]);
    // O termo na pergunta indica que a entrada trata do assunto.
    const inQuestion = (row, term) => new RegExp(`(?<!\\p{L})${term}`, 'iu').test(row.question_text ?? '') ? 3 : 1;
    const keyOf = row => `${row.section_code}/${row.entry_number}`;
    const ranked = [
      ...asked.map(row => ({ row, score: Infinity })),
      ...rank(results, keyOf, inQuestion).sort((a, b) => b.score - a.score || a.row.entry_number - b.row.entry_number),
    ];
    const unique = [...new Map(ranked.reverse().map(item => [keyOf(item.row), item])).values()].reverse();
    return unique.map(({ row, score }) => ({ score, source: { reference: `${edition.title}, questão ${row.entry_number}`, question: row.question_text ?? '', text: row.body_text } }));
  }));
  return perEdition.flat().sort((a, b) => b.score - a.score).slice(0, MAX_CATECHISM).map(item => item.source);
}

/** Retorna as fontes numeradas: B1, B2… (Bíblia) e C1, C2… (catecismo). */
export async function retrieveSources(plan, edition, database) {
  const select = connect(database);
  const terms = cleanTerms(plan.terms);
  const passages = await passageSources(select, edition, plan.passages);
  const [verses, catechism] = await Promise.all([
    keywordSources(select, edition, terms, passages),
    catechismSources(select, terms, plan.catechismNumbers),
  ]);
  return [
    ...[...passages, ...verses].map(({ reference, text }, index) => ({ id: `B${index + 1}`, reference, text: text.slice(0, 6000) })),
    ...catechism.map((item, index) => ({ id: `C${index + 1}`, ...item, text: item.text.slice(0, 3000) })),
  ];
}
