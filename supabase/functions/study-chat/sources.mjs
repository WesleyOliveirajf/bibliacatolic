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
  const validId = value => typeof value === 'string' && /^[\p{L}\p{N}_-]{1,100}$/u.test(value);
  const bible = Array.isArray(body.verses) ? body.verses.slice(0, 8) : [];
  const catechism = Array.isArray(body.catechismEntries) ? body.catechismEntries.slice(0, 8) : [];
  const verses = await Promise.all(bible.map(async item => {
    if (!item || !validId(item.editionId) || !validId(item.bookId) || !Number.isInteger(item.chapter) || !Number.isInteger(item.number) || item.chapter < 1 || item.number < 1) return null;
    const [texts, books, editions] = await Promise.all([
      select('bible_verses', { select: 'verse_text', edition_id: `eq.${item.editionId}`, book_code: `eq.${item.bookId}`, chapter_number: `eq.${item.chapter}`, verse_number: `eq.${item.number}`, limit: '1' }),
      select('bible_books', { select: 'name', edition_id: `eq.${item.editionId}`, book_code: `eq.${item.bookId}`, limit: '1' }),
      select('text_editions', { select: 'title', id: `eq.${item.editionId}`, content_kind: 'eq.bible', text_available: 'eq.true', limit: '1' }),
    ]);
    if (!texts[0]?.verse_text || !books[0]?.name || !editions[0]?.title) return null;
    return { reference: `${books[0].name} ${item.chapter},${item.number} (${editions[0].title})`, text: texts[0].verse_text };
  }));
  const entries = await Promise.all(catechism.map(async item => {
    if (!item || !validId(item.editionId) || !validId(item.section) || !Number.isInteger(item.number) || item.number < 1) return null;
    const [texts, editions] = await Promise.all([
      select('catechism_entries', { select: 'entry_number,question_text,body_text', edition_id: `eq.${item.editionId}`, section_code: `eq.${item.section}`, entry_number: `eq.${item.number}`, limit: '1' }),
      select('text_editions', { select: 'title', id: `eq.${item.editionId}`, content_kind: 'eq.catechism', text_available: 'eq.true', limit: '1' }),
    ]);
    if (!texts[0]?.body_text || !editions[0]?.title) return null;
    return { edition: editions[0].title, section: item.section, number: texts[0].entry_number, question: texts[0].question_text, text: texts[0].body_text };
  }));
  return { ...body, verses: verses.filter(Boolean), catechismEntries: entries.filter(Boolean), topics: [] };
}
