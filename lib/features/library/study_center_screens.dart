import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/sources/search_text.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../bible/bible_reference_navigator.dart';
import 'study_center_catalog.dart';

/// Tela de uma trilha de estudo com barra de progresso e lista de lições.
class StudyTrackScreen extends StatelessWidget {
  const StudyTrackScreen({
    super.key,
    required this.track,
    required this.settings,
    this.bibleRepository,
    this.audioService,
  });

  final StudyTrack track;
  final AppSettingsController settings;
  final BibleRepository? bibleRepository;
  final AudioService? audioService;

  void _openLesson(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyLessonScreen(
          track: track,
          lessonIndex: index,
          settings: settings,
          bibleRepository: bibleRepository,
          audioService: audioService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(track.title)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final completed = settings.completedLessonsCount(track.lessonIds);
          final total = track.lessons.length;
          final progress = total == 0 ? 0.0 : completed / total;
          final nextIndex = track.lessons.indexWhere(
            (lesson) => !settings.isStudyLessonCompleted(lesson.id),
          );
          final startIndex = nextIndex == -1 ? 0 : nextIndex;

          return LiturgicalPage(
            children: [
              Card(
                color: scheme.primaryContainer.withValues(alpha: 0.45),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              track.level.label,
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              '$total lições • ~${track.estimatedMinutes} min',
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        track.subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurface,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            'Progresso: $completed de $total concluídas',
                            key: const Key('study_track_progress_label'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${(progress * 100).round()}%',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        key: const Key('study_track_start_button'),
                        onPressed: () => _openLesson(context, startIndex),
                        icon: Icon(
                          completed == 0
                              ? Icons.play_arrow_rounded
                              : Icons.menu_book_rounded,
                        ),
                        label: Text(
                          completed == 0
                              ? 'Começar primeira lição'
                              : completed == total
                              ? 'Revisar desde a lição 1'
                              : 'Continuar na lição ${startIndex + 1}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const LiturgicalHeading('Lições da trilha'),
              const SizedBox(height: 10),
              for (var i = 0; i < track.lessons.length; i++) ...[
                _LessonListTile(
                  key: Key('study_lesson_card_${track.lessons[i].id}'),
                  lesson: track.lessons[i],
                  completed: settings.isStudyLessonCompleted(
                    track.lessons[i].id,
                  ),
                  onTap: () => _openLesson(context, i),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _LessonListTile extends StatelessWidget {
  const _LessonListTile({
    super.key,
    required this.lesson,
    required this.completed,
    required this.onTap,
  });

  final StudyLesson lesson;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: completed
                    ? scheme.primary
                    : scheme.surfaceContainerHigh,
                foregroundColor: completed
                    ? scheme.onPrimary
                    : scheme.onSurfaceVariant,
                child: completed
                    ? const Icon(Icons.check_rounded, size: 18)
                    : Text(
                        '${lesson.number}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lesson.summary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${lesson.durationMinutes} min • ${lesson.anchorReference}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '• ${lesson.cicReference}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tela didática de uma lição: texto, referência bíblica clicável, áudio TTS,
/// mini-revisão interativa e oração final.
class StudyLessonScreen extends StatefulWidget {
  const StudyLessonScreen({
    super.key,
    required this.track,
    required this.lessonIndex,
    required this.settings,
    this.bibleRepository,
    this.audioService,
  });

  final StudyTrack track;
  final int lessonIndex;
  final AppSettingsController settings;
  final BibleRepository? bibleRepository;
  final AudioService? audioService;

  @override
  State<StudyLessonScreen> createState() => _StudyLessonScreenState();
}

class _StudyLessonScreenState extends State<StudyLessonScreen> {
  final Map<int, int> _selectedAnswers = {};

  StudyLesson get _lesson => widget.track.lessons[widget.lessonIndex];

  bool get _hasNext => widget.lessonIndex + 1 < widget.track.lessons.length;

  List<AudioSegment> _buildAudioSegments() {
    final lesson = _lesson;
    return [
      AudioSegment(
        id: '${lesson.id}_intro',
        label: 'Passagem âncora',
        text:
            'Lição ${lesson.number}: ${lesson.title}. '
            'Passagem bíblica: ${lesson.anchorReference}. ${lesson.anchorQuote}',
      ),
      for (var i = 0; i < lesson.sections.length; i++)
        AudioSegment(
          id: '${lesson.id}_sec_$i',
          label: lesson.sections[i].heading,
          text: '${lesson.sections[i].heading}. ${lesson.sections[i].body}',
        ),
      AudioSegment(
        id: '${lesson.id}_church',
        label: 'Na Igreja e no Catecismo',
        text:
            'Na Igreja e no Catecismo: ${lesson.churchTeaching} '
            'Oração final: ${lesson.prayer}',
      ),
    ];
  }

  Future<void> _openReference(String reference) async {
    final bible = widget.bibleRepository;
    final audio = widget.audioService;
    if (bible == null || audio == null) return;
    await openBibleReference(
      context: context,
      reference: reference,
      bibleRepository: bible,
      audioService: audio,
      settings: widget.settings,
    );
  }

  void _goToNextLesson() {
    widget.settings.markStudyLessonCompleted(_lesson.id);
    if (!_hasNext) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => StudyLessonScreen(
          track: widget.track,
          lessonIndex: widget.lessonIndex + 1,
          settings: widget.settings,
          bibleRepository: widget.bibleRepository,
          audioService: widget.audioService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lesson = _lesson;
    final canOpenBible =
        widget.bibleRepository != null && widget.audioService != null;

    return Scaffold(
      appBar: AppBar(
        title: Text('Lição ${lesson.number} de ${widget.track.lessons.length}'),
      ),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) {
          final bodyStyle = AppTheme.readingStyle(
            context,
            widget.settings.fontSize,
          );
          final isCompleted = widget.settings.isStudyLessonCompleted(lesson.id);

          return LiturgicalPage(
            children: [
              Text(
                widget.track.title.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.tertiary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 6),
              Text(lesson.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.schedule_outlined, size: 16),
                    label: Text('${lesson.durationMinutes} min de estudo'),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.account_balance_outlined, size: 16),
                    label: Text(lesson.cicReference),
                  ),
                  FontSizeControls(settings: widget.settings),
                ],
              ),
              if (widget.audioService != null) ...[
                const SizedBox(height: 14),
                AudioControlCard(
                  audioService: widget.audioService!,
                  settings: widget.settings,
                  contentId: 'study_lesson_${lesson.id}',
                  contentTitle: lesson.title,
                  segments: _buildAudioSegments(),
                ),
              ],
              const SizedBox(height: 16),
              // Passagem bíblica âncora
              Card(
                color: scheme.tertiaryContainer.withValues(alpha: 0.55),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            size: 18,
                            color: scheme.tertiary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Passagem bíblica âncora • ${lesson.anchorReference}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onTertiaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        lesson.anchorQuote,
                        style: bodyStyle.copyWith(fontStyle: FontStyle.italic),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (canOpenBible)
                            FilledButton.tonalIcon(
                              key: Key(
                                'study_open_bible_${lesson.anchorReference}',
                              ),
                              onPressed: () =>
                                  _openReference(lesson.anchorReference),
                              icon: const Icon(Icons.auto_stories_outlined),
                              label: Text(
                                'Ler ${lesson.anchorReference} na Bíblia',
                              ),
                            ),
                          for (final ref in lesson.additionalReferences)
                            ActionChip(
                              key: Key('study_ref_$ref'),
                              avatar: const Icon(
                                Icons.bookmark_border_rounded,
                                size: 16,
                              ),
                              label: Text(ref),
                              onPressed: canOpenBible
                                  ? () => _openReference(ref)
                                  : null,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (final section in lesson.sections) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.heading,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(section.body, style: bodyStyle),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              // Na Igreja e no Catecismo
              Card(
                color: scheme.secondaryContainer.withValues(alpha: 0.55),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.account_balance_outlined,
                            size: 18,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'O que ensina a Igreja (${lesson.cicReference})',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(lesson.churchTeaching, style: bodyStyle),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Mini-revisão interativa
              const LiturgicalHeading('Para fixar (mini-revisão)'),
              const SizedBox(height: 10),
              for (var qIndex = 0; qIndex < lesson.quiz.length; qIndex++) ...[
                _QuizQuestionCard(
                  questionIndex: qIndex,
                  question: lesson.quiz[qIndex],
                  selectedIndex: _selectedAnswers[qIndex],
                  onSelect: (optIndex) {
                    setState(() {
                      _selectedAnswers[qIndex] = optIndex;
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],
              // Oração final
              Card(
                color: scheme.primaryContainer.withValues(alpha: 0.4),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.volunteer_activism_outlined,
                            size: 18,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Oração para encerrar',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        lesson.prayer,
                        style: bodyStyle.copyWith(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    key: const Key('study_toggle_complete_button'),
                    onPressed: () =>
                        widget.settings.toggleStudyLessonCompleted(lesson.id),
                    icon: Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.check_circle_outline_rounded,
                    ),
                    label: Text(
                      isCompleted
                          ? 'Lição concluída'
                          : 'Marcar como concluída',
                    ),
                  ),
                  FilledButton.icon(
                    key: const Key('study_next_lesson_button'),
                    onPressed: _goToNextLesson,
                    icon: Icon(
                      _hasNext
                          ? Icons.arrow_forward_rounded
                          : Icons.done_all_rounded,
                    ),
                    label: Text(
                      _hasNext
                          ? 'Concluir e ir para lição ${lesson.number + 1}'
                          : 'Concluir trilha',
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuizQuestionCard extends StatelessWidget {
  const _QuizQuestionCard({
    required this.questionIndex,
    required this.question,
    required this.selectedIndex,
    required this.onSelect,
  });

  final int questionIndex;
  final StudyQuizQuestion question;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final answered = selectedIndex != null;
    final isCorrect = selectedIndex == question.correctIndex;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${questionIndex + 1}. ${question.question}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < question.options.length; i++) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _QuizOptionTile(
                  key: Key('study_quiz_${questionIndex}_opt_$i'),
                  label: question.options[i],
                  selected: selectedIndex == i,
                  answered: answered,
                  isCorrectOption: i == question.correctIndex,
                  onTap: () => onSelect(i),
                ),
              ),
            ],
            if (answered) ...[
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCorrect
                      ? scheme.primaryContainer.withValues(alpha: 0.65)
                      : scheme.errorContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${isCorrect ? 'Correto! ' : 'Quase lá: '}${question.explanation}',
                  key: Key('study_quiz_${questionIndex}_feedback'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isCorrect
                        ? scheme.onPrimaryContainer
                        : scheme.onErrorContainer,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuizOptionTile extends StatelessWidget {
  const _QuizOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.answered,
    required this.isCorrectOption,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool answered;
  final bool isCorrectOption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Color borderColor = colors.outlineVariant;
    Color fillColor = colors.surfaceContainerHigh.withValues(alpha: 0.45);
    IconData icon = Icons.radio_button_unchecked_rounded;
    Color iconColor = colors.onSurfaceVariant;

    if (answered) {
      if (isCorrectOption) {
        borderColor = colors.primary;
        fillColor = colors.primaryContainer.withValues(alpha: 0.55);
        icon = Icons.check_circle_rounded;
        iconColor = colors.primary;
      } else if (selected) {
        borderColor = colors.error;
        fillColor = colors.errorContainer.withValues(alpha: 0.55);
        icon = Icons.cancel_rounded;
        iconColor = colors.error;
      }
    }

    return Material(
      color: fillColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dicionário Bíblico e Católico com busca instantânea e filtros por categoria.
class StudyGlossaryScreen extends StatefulWidget {
  const StudyGlossaryScreen({
    super.key,
    required this.settings,
    this.bibleRepository,
    this.audioService,
  });

  final AppSettingsController settings;
  final BibleRepository? bibleRepository;
  final AudioService? audioService;

  @override
  State<StudyGlossaryScreen> createState() => _StudyGlossaryScreenState();
}

class _StudyGlossaryScreenState extends State<StudyGlossaryScreen> {
  GlossaryCategory _category = GlossaryCategory.all;
  String _query = '';

  List<StudyGlossaryEntry> get _filtered {
    final q = normalizeForSearch(_query);
    return StudyCenterCatalog.glossary.where((entry) {
      if (_category != GlossaryCategory.all && entry.category != _category) {
        return false;
      }
      if (q.isEmpty) return true;
      final haystack = normalizeForSearch(
        '${entry.term} ${entry.definition} ${entry.exampleOrNote ?? ''} '
        '${entry.category.label}',
      );
      return haystack.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = _filtered;
    final canOpenBible =
        widget.bibleRepository != null && widget.audioService != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Dicionário Bíblico e Católico')),
      body: LiturgicalPage(
        children: [
          TextField(
            key: const Key('glossary_search_field'),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Buscar termo (ex.: Aliança, Graça, Lectio Divina...)',
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: GlossaryCategory.values.map((category) {
              return ChoiceChip(
                key: Key('glossary_cat_${category.name}'),
                label: Text(category.label),
                selected: _category == category,
                onSelected: (_) => setState(() => _category = category),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Nenhum termo encontrado para "$_query".',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            for (final entry in items) ...[
              Card(
                key: Key('glossary_entry_${entry.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.term,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              entry.category.label,
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.definition,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.45,
                        ),
                      ),
                      if (entry.exampleOrNote != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          entry.exampleOrNote!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                      if (entry.bibleReference != null && canOpenBible) ...[
                        const SizedBox(height: 10),
                        ActionChip(
                          avatar: const Icon(
                            Icons.menu_book_outlined,
                            size: 16,
                          ),
                          label: Text('Ler ${entry.bibleReference}'),
                          onPressed: () => openBibleReference(
                            context: context,
                            reference: entry.bibleReference!,
                            bibleRepository: widget.bibleRepository!,
                            audioService: widget.audioService!,
                            settings: widget.settings,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

/// Perguntas Frequentes da Fé Católica (apologética didática com base bíblica).
class StudyFaqScreen extends StatefulWidget {
  const StudyFaqScreen({
    super.key,
    required this.settings,
    this.bibleRepository,
    this.audioService,
  });

  final AppSettingsController settings;
  final BibleRepository? bibleRepository;
  final AudioService? audioService;

  @override
  State<StudyFaqScreen> createState() => _StudyFaqScreenState();
}

class _StudyFaqScreenState extends State<StudyFaqScreen> {
  String _query = '';

  List<StudyFaqItem> get _filtered {
    final q = normalizeForSearch(_query);
    if (q.isEmpty) return StudyCenterCatalog.faqs;
    return StudyCenterCatalog.faqs.where((item) {
      final haystack = normalizeForSearch(
        '${item.question} ${item.shortAnswer} ${item.explanation} '
        '${item.cicReference}',
      );
      return haystack.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = _filtered;
    final canOpenBible =
        widget.bibleRepository != null && widget.audioService != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Perguntas Frequentes da Fé')),
      body: LiturgicalPage(
        children: [
          TextField(
            key: const Key('faq_search_field'),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Pesquisar dúvida (ex.: Maria, 73 livros, Confissão...)',
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Nenhuma pergunta encontrada para "$_query".',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            for (final faq in items) ...[
              Card(
                key: Key('faq_card_${faq.id}'),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  title: Text(
                    faq.question,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      faq.shortAnswer,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  children: [
                    const Divider(),
                    const SizedBox(height: 6),
                    Text(
                      faq.explanation,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(
                            Icons.account_balance_outlined,
                            size: 16,
                          ),
                          label: Text(faq.cicReference),
                        ),
                        for (final ref in faq.bibleReferences)
                          ActionChip(
                            avatar: const Icon(
                              Icons.menu_book_outlined,
                              size: 16,
                            ),
                            label: Text(ref),
                            onPressed: canOpenBible
                                ? () => openBibleReference(
                                    context: context,
                                    reference: ref,
                                    bibleRepository: widget.bibleRepository!,
                                    audioService: widget.audioService!,
                                    settings: widget.settings,
                                  )
                                : null,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
