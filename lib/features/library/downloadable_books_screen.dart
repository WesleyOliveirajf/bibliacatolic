import 'package:material_ui/material_ui.dart';

import '../../data/models/bible_models.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/sources/supabase_config.dart';
import '../bible/external_link_button.dart';
import 'book_download.dart';

class DownloadableBooksScreen extends StatefulWidget {
  const DownloadableBooksScreen({
    super.key,
    required this.repository,
    this.saveFile = saveBook,
  });
  final BibleRepository repository;
  final Future<String> Function(String filename, String contents) saveFile;

  @override
  State<DownloadableBooksScreen> createState() =>
      _DownloadableBooksScreenState();
}

class _DownloadableBooksScreenState extends State<DownloadableBooksScreen> {
  late Future<BibleCatalog> _catalog;
  String? _downloading;
  int _completed = 0;

  @override
  void initState() {
    super.initState();
    _catalog = widget.repository.fetchCatalog();
  }

  Future<void> _download(BibleEdition edition, BibleBook book) async {
    setState(() {
      _downloading = '${edition.id}/${book.id}';
      _completed = 0;
    });
    try {
      final text = StringBuffer()
        ..writeln(book.name)
        ..writeln(edition.name)
        ..writeln(edition.licenseNote)
        ..writeln('Fonte: ${edition.sourceUrl}')
        ..writeln('Licença: ${edition.licenseUrl}')
        ..writeln();
      final chapters = [...book.chapters]
        ..sort((a, b) => a.number.compareTo(b.number));
      for (final item in chapters) {
        final chapter = await widget.repository.fetchChapter(
          editionId: edition.id,
          bookId: book.id,
          chapterNumber: item.number,
        );
        if (chapter.verses.isEmpty) {
          throw const FormatException('Capítulo vazio');
        }
        text.writeln('Capítulo ${chapter.number}');
        final verses = [...chapter.verses]
          ..sort((a, b) => a.number.compareTo(b.number));
        for (final verse in verses) {
          text.writeln('${verse.number}. ${verse.text}');
        }
        text.writeln();
        if (mounted) setState(() => _completed++);
      }
      if (chapters.isEmpty) throw const FormatException('Livro vazio');
      final safeId = book.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final safeEdition = edition.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final message = await widget.saveFile(
        '$safeEdition-$safeId.txt',
        text.toString(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível baixar o livro. Verifique sua conexão e tente novamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Livros para baixar')),
    body: FutureBuilder<BibleCatalog>(
      future: _catalog,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Não foi possível carregar os livros.'),
                TextButton(
                  onPressed: () => setState(
                    () => _catalog = widget.repository.fetchCatalog(),
                  ),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        final editions = snapshot.data!.editions
            .where((e) => e.textAvailable && e.books.isNotEmpty)
            .toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Livros em PDF',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final document in const [
              (
                title: 'Septuaginta em português',
                file: 'A-SEPTUAGINTA-EM-PORTUGUES.pdf',
              ),
              (
                title: 'Catecismo da Igreja Católica',
                file: 'Catecismo-da-Igreja-Catolica.pdf',
              ),
            ])
              Card(
                child: ListTile(
                  title: Text(document.title),
                  subtitle: const Text('PDF'),
                  trailing: ExternalLinkButton(
                    url:
                        '${SupabaseConfig.url}/storage/v1/object/public/livros/${document.file}?download=${document.file}',
                    label: 'Baixar PDF',
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Text(
              'Livros bíblicos em texto',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Escolha um livro para baixar em texto e estudar offline.',
            ),
            if (editions.isEmpty)
              const Text(
                'Nenhum livro bíblico em texto disponível no momento.',
              ),
            if (snapshot.data!.isDemo) Text(snapshot.data!.demoNotice),
            for (final edition in editions) ...[
              const SizedBox(height: 20),
              Text(edition.name, style: Theme.of(context).textTheme.titleLarge),
              Text('${edition.bookCountLabel} • ${edition.description}'),
              if (edition.licenseNote.isNotEmpty)
                Text(
                  edition.licenseNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              for (final book in edition.books)
                ListTile(
                  title: Text(book.name),
                  subtitle: Text(
                    _downloading == '${edition.id}/${book.id}'
                        ? 'Preparando: $_completed de ${book.chapters.length} capítulos'
                        : '${book.testament} • ${book.chapters.length} capítulos',
                  ),
                  trailing: IconButton(
                    tooltip: 'Baixar ${book.name}',
                    onPressed: _downloading == null
                        ? () => _download(edition, book)
                        : null,
                    icon: const Icon(Icons.download_outlined),
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );
}
