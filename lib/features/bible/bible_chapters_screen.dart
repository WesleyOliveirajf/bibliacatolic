import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/bible_models.dart';
import '../../data/repositories/bible_repository.dart';
import '../../shared/widgets/liturgical_style.dart';
import 'bible_reader_screen.dart';

/// Seleção de capítulos para o livro escolhido dentro de uma edição bíblica.
class BibleChaptersScreen extends StatelessWidget {
  const BibleChaptersScreen({
    super.key,
    required this.repository,
    required this.catalog,
    required this.edition,
    required this.book,
    required this.settings,
    required this.audioService,
  });

  final BibleRepository repository;
  final BibleCatalog catalog;
  final BibleEdition edition;
  final BibleBook book;
  final AppSettingsController settings;
  final AudioService audioService;

  void _openChapter(BuildContext context, BibleChapter chapter) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BibleReaderScreen(
          repository: repository,
          catalog: catalog,
          initialEditionId: edition.id,
          bookId: book.id,
          initialBookName: book.name,
          initialChapterNumber: chapter.number,
          settings: settings,
          audioService: audioService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Livros longos (Salmos tem 150) usam botões só com o número.
    final compact = book.chapters.length > 12;

    return Scaffold(
      appBar: AppBar(title: Text(book.name)),
      body: LiturgicalPage(
        children: [
          Card(
            color: scheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    edition.name,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onTertiaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${book.name} (${book.abbreviation}) • ${book.testament}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.onTertiaryContainer,
                    ),
                  ),
                  if (book.isDeuterocanonical) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Livro deuterocanônico presente no cânon católico '
                      '(rotulagem informativa conforme a seção 9 do SDD).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onTertiaryContainer,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const LiturgicalHeading('Escolha um capítulo'),
          const SizedBox(height: 10),
          if (book.chapters.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Nenhum capítulo disponível para este livro.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: book.chapters.map((chapter) {
                return Semantics(
                  button: true,
                  label: 'Abrir ${book.name}, Capítulo ${chapter.number}',
                  child: FilledButton.tonal(
                    key: Key('bible_chapter_${book.id}_${chapter.number}'),
                    style: FilledButton.styleFrom(
                      minimumSize: Size(compact ? 64 : 124, 52),
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 8 : 18,
                        vertical: 14,
                      ),
                    ),
                    onPressed: () => _openChapter(context, chapter),
                    child: Text(
                      compact
                          ? '${chapter.number}'
                          : 'Capítulo ${chapter.number}',
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
