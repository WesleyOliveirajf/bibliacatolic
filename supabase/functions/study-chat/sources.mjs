// Reconstrói as fontes a partir do banco. O texto enviado pelo navegador não
// é usado como prova, pois qualquer pessoa pode alterar uma requisição HTTP.
export async function verifySources(body, { url, key, fetcher = fetch }) {
  if (!url || !key) throw new Error('Banco não configurado');
  async function select(table, params) {
    const uri = new URL(`/rest/v1/${table}`, url);
    for (const [name, value] of Object.entries(params)) uri.searchParams.set(name, value);
    const response = await fetcher(uri, { headers: { apikey: key } });
    if (!response.ok) throw new Error('Falha ao consultar fonte');
    const rows = await response.json();
    if (!Array.isArray(rows)) throw new Error('Resposta inválida do banco');
    return rows;
  }
  // Apenas identificadores sem operadores PostgREST entram nos filtros em lote.
  const validId = value => typeof value === 'string' && /^[\p{L}\p{N}_-]{1,100}$/u.test(value);
  const validNumber = value => Number.isSafeInteger(value) && value > 0;
  const requested = Array.isArray(body.verses) ? body.verses.slice(0, 40) : [];
  const bible = requested
    .filter(item => item && validId(item.editionId) && validId(item.bookId) && validNumber(item.chapter) && validNumber(item.number));
  const catechism = (Array.isArray(body.catechismEntries) ? body.catechismEntries.slice(0, 8) : [])
    .filter(item => item && validId(item.editionId) && validId(item.section) && validNumber(item.number));

  const unique = values => [...new Set(values)];
  const editionIds = unique([...bible, ...catechism].map(item => item.editionId));
  // Os pares/tuplas completos evitam combinar livro, edição e número de fontes
  // diferentes. Os metadados são lidos uma vez por requisição, sem cache global.
  const verseFilters = unique(bible.map(item => `and(edition_id.eq.${item.editionId},book_code.eq.${item.bookId},chapter_number.eq.${item.chapter},verse_number.eq.${item.number})`));
  const bookFilters = unique(bible.map(item => `and(edition_id.eq.${item.editionId},book_code.eq.${item.bookId})`));
  const entryFilters = unique(catechism.map(item => `and(edition_id.eq.${item.editionId},section_code.eq.${item.section},entry_number.eq.${item.number})`));
  const selectBatch = (table, columns, filters) => filters.length === 0
    ? Promise.resolve([])
    : select(table, { select: columns, or: `(${filters.join(',')})`, limit: String(filters.length) });

  const [verseRows, bookRows, entryRows, editionRows] = await Promise.all([
    selectBatch('bible_verses', 'edition_id,book_code,chapter_number,verse_number,verse_text', verseFilters),
    selectBatch('bible_books', 'edition_id,book_code,name', bookFilters),
    selectBatch('catechism_entries', 'edition_id,section_code,entry_number,question_text,body_text', entryFilters),
    editionIds.length === 0 ? Promise.resolve([]) : select('text_editions', {
      select: 'id,title,content_kind', id: `in.(${editionIds.join(',')})`,
      text_available: 'eq.true', limit: String(editionIds.length),
    }),
  ]);
  const verseKey = row => `${row.edition_id}/${row.book_code}/${row.chapter_number}/${row.verse_number}`;
  const bookKey = row => `${row.edition_id}/${row.book_code}`;
  const entryKey = row => `${row.edition_id}/${row.section_code}/${row.entry_number}`;
  const texts = new Map(verseRows.map(row => [verseKey(row), row]));
  const books = new Map(bookRows.map(row => [bookKey(row), row]));
  const catechismTexts = new Map(entryRows.map(row => [entryKey(row), row]));
  const editions = new Map(editionRows.map(row => [row.id, row]));

  const verses = bible.map(item => {
    const text = texts.get(`${item.editionId}/${item.bookId}/${item.chapter}/${item.number}`);
    const book = books.get(`${item.editionId}/${item.bookId}`);
    const edition = editions.get(item.editionId);
    if (!text?.verse_text || !book?.name || !edition?.title || edition.content_kind !== 'bible') return null;
    return { reference: `${book.name} ${item.chapter},${item.number} (${edition.title})`, text: text.verse_text };
  });
  const entries = catechism.map(item => {
    const text = catechismTexts.get(`${item.editionId}/${item.section}/${item.number}`);
    const edition = editions.get(item.editionId);
    if (!text?.body_text || !edition?.title || edition.content_kind !== 'catechism') return null;
    return { edition: edition.title, section: item.section, number: text.entry_number, question: text.question_text, text: text.body_text };
  });
  const found = verses.filter(Boolean);
  // Passagem pedida por inteiro: responder com parte dela mudaria o sentido.
  if (body.requireAllVerses === true && (requested.length === 0 || found.length !== requested.length)) {
    throw new Error('Passagem incompleta');
  }
  return { ...body, verses: found, catechismEntries: entries.filter(Boolean), topics: [] };
}
