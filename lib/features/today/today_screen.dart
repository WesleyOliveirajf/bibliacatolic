import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/content_state.dart';
import '../../data/models/liturgy_models.dart';
import '../../data/repositories/liturgy_repository.dart';
import '../../data/sources/saint_catalog.dart';
import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../../shared/widgets/site_footer.dart';
import '../prayers/rosary_catalog.dart';
import '../prayers/rosary_screen.dart';
import 'celebration_card.dart';
import 'official_liturgy_card.dart';
import 'reading_detail_screen.dart';
import 'reflection_detail_screen.dart';
import 'rosary_card.dart';
import 'saint_detail_screen.dart';
import 'saint_of_the_day_card.dart';

/// Tela "Hoje" organizada na ordem exigida pelo SDD (seção 18):
/// Celebração → Leituras → Reflexão diária.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.repository,
    required this.audioService,
    required this.settings,
    this.referenceDate,
  });

  final LiturgyRepository repository;
  final AudioService audioService;
  final AppSettingsController settings;
  final DateTime? referenceDate;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  ContentState<LiturgicalDay> _state = const ContentLoading();
  late final AppLifecycleListener _lifecycle;
  DateTime? _loadedDate;
  Timer? _midnightTimer;
  int _requestId = 0;
  Future<LiturgicalDay>? _reflectionRequest;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshDate);
    _load();
  }

  @override
  void didUpdateWidget(covariant TodayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.repository != oldWidget.repository ||
        !DateUtils.isSameDay(widget.referenceDate, oldWidget.referenceDate)) {
      _load();
    }
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _refreshDate() {
    if (widget.referenceDate != null) return;
    final now = DateTime.now();
    if (!DateUtils.isSameDay(_loadedDate, now)) {
      _load();
    } else {
      _scheduleMidnight(now);
    }
  }

  void _scheduleMidnight(DateTime now) {
    _midnightTimer?.cancel();
    if (widget.referenceDate != null) return;
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(midnight.difference(now), _refreshDate);
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    final now = DateTime.now();
    final date = widget.referenceDate ?? now;
    _loadedDate = date;
    _scheduleMidnight(now);
    setState(() {
      _state = const ContentLoading();
      _reflectionRequest = null;
    });
    try {
      final repository = widget.repository;
      final day = await (repository is ProgressiveLiturgyRepository
          ? repository.fetchReadings(date)
          : repository.fetchDay(date));
      if (!mounted || requestId != _requestId) return;
      if (day == null) {
        setState(() {
          _state = const ContentEmpty(
            title: 'Sem conteúdo litúrgico para esta data',
            message: 'Não há dados disponíveis para o dia selecionado.',
          );
        });
        return;
      }
      setState(() {
        _state = ContentData(day);
        if (repository is ProgressiveLiturgyRepository) {
          _reflectionRequest =
              Future<LiturgicalDay?>.sync(() => repository.fetchDay(date)).then(
                (completeDay) => completeDay ?? day,
                onError: (Object _) => day,
              );
        }
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _state = const ContentError(
          title: 'Não foi possível carregar a tela Hoje',
          message:
              'Não conseguimos obter a liturgia. Verifique sua conexão e '
              'tente novamente.',
        );
      });
    }
  }

  void _openReading(LiturgicalDay day, LiturgicalReading reading) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReadingDetailScreen(
          reading: reading,
          isDemo: day.isDemo,
          demoNotice: day.demoNotice,
          audioService: widget.audioService,
          settings: widget.settings,
        ),
      ),
    );
  }

  void _openReflection(LiturgicalDay day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReflectionDetailScreen(
          reflection: day.reflection,
          celebrationTitle: day.celebrationTitle,
          isDemo: day.isReflectionDemo,
          demoNotice: day.reflectionNotice,
          audioService: widget.audioService,
          settings: widget.settings,
        ),
      ),
    );
  }

  void _openSaint(DailySaint saint) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SaintDetailScreen(
          saint: saint,
          audioService: widget.audioService,
          settings: widget.settings,
        ),
      ),
    );
  }

  void _openRosary(DailyRosary rosary) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RosaryScreen(
          rosary: rosary,
          audioService: widget.audioService,
          settings: widget.settings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (_state) {
      ContentLoading() => const LoadingStateView(
        message: 'Carregando celebração e leituras...',
      ),
      ContentEmpty(:final title, :final message) => _withOfficialLiturgy(
        EmptyStateView(
          title: title,
          message: message,
          icon: Icons.event_busy_outlined,
          actionLabel: 'Recarregar',
          onAction: _load,
        ),
      ),
      ContentError(:final title, :final message) => _withOfficialLiturgy(
        ErrorStateView(title: title, message: message, onRetry: _load),
      ),
      ContentData(:final data) => _buildContent(context, data),
    };
  }

  /// Mantém o acesso à fonte oficial quando faltam leituras para a data.
  Widget _withOfficialLiturgy(Widget stateView) {
    return LiturgicalPage(
      children: [_pageHeading(context), stateView, const OfficialLiturgyCard()],
    );
  }

  Widget _buildContent(BuildContext context, LiturgicalDay day) {
    final heading = _pageHeading(context);
    final date =
        _loadedDate ?? DateTime.tryParse(day.isoDate) ?? DateTime.now();
    final rosary = RosaryCatalog.forDate(
      date,
      liturgicalSeason: day.liturgicalSeason,
    );
    final rosaryCard = DailyRosaryCard(
      rosary: rosary,
      onTap: () => _openRosary(rosary),
    );
    final rosarySection = [
      const LiturgicalHeading('Santo Terço', key: Key('today_section_rosary')),
      const SizedBox(height: 12),
      rosaryCard,
    ];
    final saint = SaintCatalog.forLiturgicalDay(day, _loadedDate);
    final saintCard = SaintOfTheDayCard(
      saint: saint,
      onTap: () => _openSaint(saint),
    );
    final celebration = [
      const LiturgicalHeading(
        'Celebração',
        key: Key('today_section_celebration'),
      ),
      const SizedBox(height: 12),
      CelebrationCard(day: day),
      if (day.isDemo) ...[
        const SizedBox(height: 12),
        DemoBanner(title: 'Dia de demonstração', message: day.demoNotice),
      ],
    ];
    final readings = [
      const LiturgicalHeading(
        'Leituras do dia',
        key: Key('today_section_readings'),
      ),
      const SizedBox(height: 12),
      ..._buildReadingCards(context, day),
      if (day.sourceNotice.isNotEmpty) ...[
        const SizedBox(height: 2),
        DemoBanner(title: 'Fonte das leituras', message: day.sourceNotice),
      ],
    ];
    final reflection = [
      const LiturgicalHeading(
        'Reflexão diária',
        key: Key('today_section_reflection'),
      ),
      const SizedBox(height: 12),
      if (_reflectionRequest == null)
        _buildReflectionCard(context, day)
      else
        FutureBuilder<LiturgicalDay>(
          key: ObjectKey(_reflectionRequest),
          future: _reflectionRequest,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Carregando reflexão...',
                    key: Key('today_reflection_loading'),
                  ),
                ),
              );
            }
            return _buildReflectionCard(context, snapshot.data ?? day);
          },
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            key: const PageStorageKey('today_page'),
            scrollCacheExtent: const ScrollCacheExtent.pixels(500),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: wide
                ? const EdgeInsets.fromLTRB(24, 30, 24, 32)
                : const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              heading,
              const SizedBox(height: 24),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 13,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...celebration,
                          const SizedBox(height: 28),
                          ...readings,
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...rosarySection,
                          const SizedBox(height: 12),
                          saintCard,
                          const SizedBox(height: 24),
                          ...reflection,
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                ...celebration,
                const SizedBox(height: 12),
                ...rosarySection,
                const SizedBox(height: 12),
                saintCard,
                const SizedBox(height: 24),
                ...readings,
                const SizedBox(height: 14),
                ...reflection,
              ],
              const SizedBox(height: 32),
              const SiteFooter(),
            ],
          ),
        );
      },
    );
  }

  Widget _pageHeading(BuildContext context) {
    return Semantics(
      header: true,
      headingLevel: 1,
      child: Text(
        'Liturgia de hoje',
        style: Theme.of(context).textTheme.headlineLarge,
      ),
    );
  }

  List<Widget> _buildReadingCards(BuildContext context, LiturgicalDay day) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return [
      if (day.readings.isEmpty)
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('Nenhuma leitura disponível para esta data.'),
          ),
        )
      else
        ...day.readings.map(
          (reading) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: Key('today_reading_${reading.id}'),
                onTap: () => _openReading(day, reading),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      LiturgicalIcon(switch (reading.kind.toLowerCase()) {
                        final kind when kind.startsWith('evangelho') =>
                          Icons.auto_stories_outlined,
                        final kind when kind.startsWith('salmo') =>
                          Icons.music_note_rounded,
                        _ => Icons.menu_book_outlined,
                      }),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reading.kind.toUpperCase(),
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary,
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              reading.title,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              reading.reference,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: colorScheme.tertiary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _buildReflectionCard(BuildContext context, LiturgicalDay day) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      color: colorScheme.tertiaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('today_reflection_card'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openReflection(day),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LiturgicalCross(color: colorScheme.onTertiaryContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      day.reflection.anchorReference,
                      style: textTheme.labelLarge?.copyWith(
                        color: colorScheme.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                day.reflection.title,
                style: textTheme.titleLarge?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                day.reflection.anchorExcerpt,
                style: AppTheme.readingStyle(context, 16).copyWith(
                  color: colorScheme.onTertiaryContainer,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 6,
                children: [
                  Text(
                    day.reflection.editorialStatus,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onTertiaryContainer,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          'Ler reflexão',
                          style: textTheme.labelLarge?.copyWith(
                            color: colorScheme.onTertiaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: colorScheme.onTertiaryContainer,
                        size: 18,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
