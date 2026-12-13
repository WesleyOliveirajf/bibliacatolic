import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../data/models/bible_models.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/sources/supabase_config.dart';
import '../../shared/widgets/study_assistant_button.dart';
import 'study_sources.dart';

class StudyChatScreen extends StatefulWidget {
  const StudyChatScreen({
    super.key,
    required this.bible,
    required this.library,
  });
  final BibleRepository bible;
  final LibraryRepository library;

  @override
  State<StudyChatScreen> createState() => _StudyChatScreenState();
}

class _StudyChatScreenState extends State<StudyChatScreen> {
  final _question = TextEditingController();
  final _messages = <({bool user, String text})>[];
  final _lastMessage = GlobalKey();
  bool _loading = false;
  List<BibleEdition> _editions = [];
  String? _editionId;
  bool _loadingEditions = true;

  @override
  void initState() {
    super.initState();
    _loadEditions();
  }

  Future<void> _loadEditions() async {
    try {
      final catalog = await widget.bible.fetchCatalog();
      if (!mounted) return;
      final editions = catalog.editions
          .where((edition) => edition.textAvailable)
          .toList();
      setState(() {
        _editions = editions;
        _editionId = editions.isEmpty ? null : editions.first.id;
        _loadingEditions = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingEditions = false);
    }
  }

  /// A resposta pode surgir abaixo da área visível: leva a tela até o início.
  void _showLastMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _lastMessage.currentContext;
      if (target != null) Scrollable.ensureVisible(target);
    });
  }

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final question = _question.text.trim();
    if (question.isEmpty || _loading || _editionId == null) return;
    setState(() {
      _messages.add((user: true, text: question));
      _loading = true;
      _question.clear();
    });
    _showLastMessage();
    try {
      final sources = await StudySources(
        widget.bible,
        library: widget.library,
        editionId: _editionId,
      ).search(question);
      final response = await http
          .post(
            Uri.parse('${SupabaseConfig.url}/functions/v1/study-chat'),
            headers: {
              'apikey': SupabaseConfig.publishableKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'question': question,
              'verses': [
                for (final hit in sources.verses)
                  {
                    'editionId': hit.edition.id,
                    'bookId': hit.book.id,
                    'chapter': hit.chapterNumber,
                    'number': hit.verse.number,
                    'reference':
                        '${hit.book.name} ${hit.chapterNumber},${hit.verse.number} (${hit.edition.name})',
                    'text': hit.verse.text,
                  },
              ],
              'catechismEntries': [
                for (final item in sources.catechismEntries)
                  {
                    'editionId': item.entry.editionId,
                    'edition': item.editionTitle,
                    'section': item.entry.sectionCode,
                    'number': item.entry.entryNumber,
                    'question': item.entry.questionText,
                    'text': item.entry.bodyText,
                  },
              ],
              'topics': [
                for (final topic in sources.catechismTopics)
                  {
                    'title': topic.title,
                    'range': topic.paragraphRangeLabel,
                    'url': topic.officialUri.toString(),
                  },
              ],
            }),
          )
          .timeout(const Duration(seconds: 60));
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode != 200) {
        final message = data is Map<String, dynamic> ? data['error'] : null;
        if (mounted) {
          setState(
            () => _messages.add((
              user: false,
              text: message is String && message.isNotEmpty
                  ? message
                  : 'Não foi possível responder agora. Tente novamente.',
            )),
          );
        }
        return;
      }
      final answer = data is Map<String, dynamic> ? data['answer'] : null;
      if (answer is! String || answer.trim().isEmpty) {
        throw const FormatException();
      }
      final references = <String>[
        for (final hit in sources.verses)
          '${hit.book.name} ${hit.chapterNumber},${hit.verse.number} (${hit.edition.name})',
        for (final item in sources.catechismEntries)
          '${item.editionTitle}, questão ${item.entry.entryNumber}',
      ];
      final sourceList = references.isEmpty
          ? ''
          : '\n\nFontes encontradas para consulta:\n${references.map((reference) => '• $reference').join('\n')}';
      if (mounted) {
        setState(
          () => _messages.add((user: false, text: '$answer$sourceList')),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _messages.add((
            user: false,
            text: 'Não foi possível responder agora. Verifique a conexão e tente novamente.',
          )),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _showLastMessage();
      }
    }
  }

  Widget _messageCard(
    int index,
    ({bool user, String text}) message,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return _Message(
      key: index == _messages.length - 1 ? _lastMessage : null,
      author: message.user ? 'Você' : 'Assistente',
      text: message.text,
      announce: !message.user && index == _messages.length - 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: message.user
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              color: message.user
                  ? colors.primaryContainer
                  : colors.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!message.user) ...[
                          const StudyRobot(size: 26),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            message.user ? 'Você' : 'Assistente',
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SelectableText(message.text),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const StudyRobot(size: 32),
            const SizedBox(width: 10),
            Flexible(
              child: Semantics(
                headingLevel: 1,
                child: Text(
                  'Assistente de estudos',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverList.list(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          child: Text(
                            'As perguntas e os trechos encontrados são enviados ao serviço de IA. Confira as referências: a resposta pode conter erros.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: _loadingEditions
                              ? const LinearProgressIndicator(
                                  semanticsLabel: 'Carregando as Bíblias',
                                )
                              : _editions.isEmpty
                              ? TextButton(
                                  onPressed: _loadEditions,
                                  child: const Text(
                                    'Não foi possível carregar as Bíblias. Tentar novamente',
                                  ),
                                )
                              : DropdownButtonFormField<String>(
                                  initialValue: _editionId,
                                  decoration: const InputDecoration(
                                    labelText: 'Bíblia para o assistente',
                                  ),
                                  items: [
                                    for (final edition in _editions)
                                      DropdownMenuItem(
                                        value: edition.id,
                                        child: Text(
                                          edition.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: _loading
                                      ? null
                                      : (value) =>
                                            setState(() => _editionId = value),
                                  isExpanded: true,
                                ),
                        ),
                      ],
                    ),
                    if (_messages.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: _AssistantWelcome(),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.all(16),
                        // Sem carregamento preguiçoso: a última mensagem precisa
                        // existir para a tela rolar até ela.
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (index, message) in _messages.indexed)
                                _messageCard(index, message, theme, colors),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (_loading)
                Semantics(
                  container: true,
                  liveRegion: true,
                  label: 'Buscando fontes e preparando a resposta',
                  child: const ExcludeSemantics(
                    child: LinearProgressIndicator(),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _question,
                        maxLength: 600,
                        maxLines: 3,
                        minLines: 1,
                        decoration: const InputDecoration(
                          labelText: 'Sua pergunta',
                          hintText: 'Faça uma pergunta sobre a fé ou a Bíblia',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _loading || _editionId == null ? null : _send,
                      tooltip: 'Enviar pergunta',
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Para o leitor de tela, cada mensagem é um bloco só, com o autor. A resposta
/// mais recente é anunciada assim que chega.
class _Message extends StatelessWidget {
  const _Message({
    super.key,
    required this.author,
    required this.text,
    required this.announce,
    required this.child,
  });

  final String author;
  final String text;
  final bool announce;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: announce,
    label: '$author: $text',
    excludeSemantics: true,
    child: child,
  );
}

class _AssistantWelcome extends StatelessWidget {
  const _AssistantWelcome();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const StudyRobot(size: 88),
          const SizedBox(height: 16),
          Semantics(
            headingLevel: 2,
            child: Text(
              'Olá, eu sou o assistente de estudos',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pergunte sobre a Bíblia, a fé e a tradição. Eu busco os trechos e respondo com as fontes.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
