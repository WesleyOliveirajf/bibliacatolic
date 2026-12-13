import '../../data/models/bible_models.dart';
import '../../data/models/library_models.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/sources/search_text.dart';
import '../library/cic_guide_screen.dart';

/// Busca inicial por referência ou palavras, sem gerar respostas com IA.
class StudySources {
  const StudySources(this.bible, {this.library, this.editionId});

  final BibleRepository bible;
  final String? editionId;
  final LibraryRepository? library;

  Future<StudySourceResult> search(String question) async {
    final input = question.trim();
    if (input.isEmpty) return const StudySourceResult([], []);

    final reference = RegExp(
      r'\b([1-3]?\s*[\p{L}]+\.?\s+\d{1,3}\s*[,.:]\s*\d{1,3})',
      unicode: true,
    ).firstMatch(input);
    final queries = <String>[
      if (reference != null) reference.group(1)!.trim(),
      ...input
          .toLowerCase()
          .split(RegExp(r'[^\p{L}]+', unicode: true))
          .where((word) => word.length >= 5 && !_stopWords.contains(word))
          .take(3),
    ];
    final verses = <BibleVerseHit>[];
    final seen = <String>{};
    for (final query in queries.toSet()) {
      for (final hit in await bible.searchVerses(query, editionId: editionId)) {
        if (query != reference?.group(1)?.trim()) {
          final normalizedText = normalizeForSearch(hit.verse.text);
          final normalizedQuery = normalizeForSearch(query);
          final words = normalizedText.split(
            RegExp(r'[^\p{L}]+', unicode: true),
          );
          if (!words.contains(normalizedQuery)) continue;
        }
        final id =
            '${hit.edition.id}/${hit.book.id}/${hit.chapterNumber}/${hit.verse.number}';
        if (seen.add(id)) verses.add(hit);
        if (verses.length >= 8) break;
      }
      if (verses.length >= 8) break;
    }
    final normalized = normalizeForSearch(input);
    final topics = CicCatalog.sections
        .where(
          (section) => section.themes.any(
            (theme) => normalized.contains(normalizeForSearch(theme)),
          ),
        )
        .take(3)
        .toList();
    final catechismEntries = <StudyCatechismEntry>[];
    final library = this.library;
    if (library != null) {
      final catalog = await library.fetchCatalog();
      final seenEntries = <String>{};
      for (final edition in catalog.catechisms.where(
        (item) => item.textAvailable,
      )) {
        for (final query in queries.toSet().where(
          (item) => item != reference?.group(1)?.trim(),
        )) {
          for (final entry in await library.searchCatechism(
            editionId: edition.id,
            query: query,
          )) {
            final id =
                '${entry.editionId}/${entry.sectionCode}/${entry.entryNumber}';
            if (seenEntries.add(id)) {
              catechismEntries.add(StudyCatechismEntry(edition.title, entry));
            }
            if (catechismEntries.length >= 8) break;
          }
          if (catechismEntries.length >= 8) break;
        }
        if (catechismEntries.length >= 8) break;
      }
    }
    return StudySourceResult(verses, topics, catechismEntries);
  }
}

const _stopWords = {
  'sobre',
  'quais',
  'qual',
  'como',
  'onde',
  'porque',
  'explica',
  'explicar',
  'segundo',
  'biblia',
  'bíblia',
  'catecismo',
  'igreja',
};

class StudySourceResult {
  const StudySourceResult(
    this.verses,
    this.catechismTopics, [
    this.catechismEntries = const [],
  ]);
  final List<BibleVerseHit> verses;
  final List<CicTopicSection> catechismTopics;
  final List<StudyCatechismEntry> catechismEntries;
}

class StudyCatechismEntry {
  const StudyCatechismEntry(this.editionTitle, this.entry);

  final String editionTitle;
  final CatechismEntry entry;
}
