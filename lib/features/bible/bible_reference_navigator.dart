import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/bible_models.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/sources/search_text.dart';
import 'bible_reader_screen.dart';

/// Referência bíblica interpretada (ex.: `Rm 13,13-14` -> livro `Rm`, cap. 13, v. 13).
class ParsedBibleReference {
  const ParsedBibleReference({
    required this.bookToken,
    required this.chapterNumber,
    this.verseNumber,
  });

  final String bookToken;
  final int chapterNumber;
  final int? verseNumber;

  static ParsedBibleReference? tryParse(String raw) {
    final match = RegExp(
      r'^([1-3]?\s*[A-Za-zÀ-ÿ]+)\.?\s*(\d{1,3})(?:\s*[,:.]\s*(\d{1,3}))?',
    ).firstMatch(raw.trim());
    if (match == null) return null;
    final chapter = int.tryParse(match[2]!);
    if (chapter == null || chapter <= 0) return null;
    final verse = match[3] == null ? null : int.tryParse(match[3]!);
    return ParsedBibleReference(
      bookToken: match[1]!.replaceAll(' ', ''),
      chapterNumber: chapter,
      verseNumber: verse,
    );
  }
}

/// Abre uma referência bíblica diretamente no [BibleReaderScreen], destacando o
/// versículo quando informado.
Future<bool> openBibleReference({
  required BuildContext context,
  required String reference,
  required BibleRepository bibleRepository,
  required AudioService audioService,
  required AppSettingsController settings,
}) async {
  final parsed = ParsedBibleReference.tryParse(reference);
  if (parsed == null) {
    _showUnavailable(context, reference);
    return false;
  }

  try {
    final catalog = await bibleRepository.fetchCatalog();
    if (!context.mounted) return false;

    final match = _findBook(catalog, parsed);
    if (match == null) {
      _showUnavailable(context, reference);
      return false;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BibleReaderScreen(
          repository: bibleRepository,
          catalog: catalog,
          initialEditionId: match.edition.id,
          bookId: match.book.id,
          initialChapterNumber: parsed.chapterNumber,
          initialVerseNumber: parsed.verseNumber,
          audioService: audioService,
          settings: settings,
        ),
      ),
    );
    return true;
  } catch (_) {
    if (context.mounted) {
      _showUnavailable(context, reference);
    }
    return false;
  }
}

({BibleEdition edition, BibleBook book})? _findBook(
  BibleCatalog catalog,
  ParsedBibleReference parsed,
) {
  String compact(String value) => value.replaceAll(' ', '').toLowerCase();

  final wanted = compact(parsed.bookToken);
  final plain = normalizeForSearch(wanted);
  final aliases = _aliasesFor(plain);

  final editions = [
    ...catalog.editions.where((e) => e.textAvailable),
    ...catalog.editions.where((e) => !e.textAvailable),
  ];

  // 1) Correspondência exata (preserva distinção entre "Jó" e "Jo").
  for (final edition in editions) {
    for (final book in edition.books) {
      if (compact(book.abbreviation) == wanted ||
          compact(book.id) == wanted ||
          compact(book.name) == wanted) {
        return (edition: edition, book: book);
      }
    }
  }

  // 2) Correspondência sem acentos ou por abreviações equivalentes.
  for (final edition in editions) {
    for (final book in edition.books) {
      final abbr = normalizeForSearch(compact(book.abbreviation));
      final id = normalizeForSearch(compact(book.id));
      final name = normalizeForSearch(compact(book.name));
      if (abbr == plain ||
          id == plain ||
          name == plain ||
          aliases.contains(abbr) ||
          aliases.contains(id)) {
        return (edition: edition, book: book);
      }
    }
  }

  return null;
}

Set<String> _aliasesFor(String token) => switch (token) {
  'sl' || 'sal' || 'slm' => const {'sl', 'sal', 'slm', 'ps'},
  '1cor' || '1co' => const {'1cor', '1co'},
  '2cor' || '2co' => const {'2cor', '2co'},
  'fl' || 'fp' || 'fil' => const {'fl', 'fp', 'fil'},
  '1tm' || '1ti' || '1tim' => const {'1tm', '1ti', '1tim'},
  '2tm' || '2ti' || '2tim' => const {'2tm', '2ti', '2tim'},
  '1jo' || '1jn' => const {'1jo', '1jn'},
  '2jo' || '2jn' => const {'2jo', '2jn'},
  '3jo' || '3jn' => const {'3jo', '3jn'},
  'tg' || 'ti' || 'tia' => const {'tg', 'ti', 'tia'},
  'ap' || 'apc' => const {'ap', 'apc'},
  'hb' || 'heb' => const {'hb', 'heb'},
  _ => {token},
};

void _showUnavailable(BuildContext context, String reference) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'A passagem "$reference" não está disponível na edição bíblica atual.',
        ),
      ),
    );
}
