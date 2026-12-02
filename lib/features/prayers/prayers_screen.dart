import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/liturgy_models.dart';
import '../../data/repositories/liturgy_repository.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';
import 'prayer_catalog.dart';

class PrayersScreen extends StatefulWidget {
  const PrayersScreen({
    super.key,
    required this.repository,
    this.audioService,
    this.settings,
  });

  final LiturgyRepository repository;
  final AudioService? audioService;
  final AppSettingsController? settings;

  @override
  State<PrayersScreen> createState() => _PrayersScreenState();
}

class _PrayersScreenState extends State<PrayersScreen> {
  late Future<LiturgicalDay?> _today;

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  @override
  void didUpdateWidget(covariant PrayersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.repository != oldWidget.repository) _loadToday();
  }

  void _loadToday() {
    _today = widget.repository.fetchDay(DateTime.now());
  }

  void _openPrayer(BuildContext context, CatholicPrayer prayer) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrayerDetailScreen(
          prayer: prayer,
          audioService: widget.audioService,
          settings: widget.settings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LiturgicalDay?>(
      future: _today,
      builder: (context, snapshot) {
        final saintPrayer = PrayerCatalog.forSaint(
          snapshot.data?.saintOfTheDay,
        );

        return RefreshIndicator(
          onRefresh: () async {
            setState(_loadToday);
            await _today;
          },
          child: LiturgicalPage(
            children: [
              const LiturgicalHeading('Santo do dia'),
              const SizedBox(height: 12),
              _SaintPrayerCard(
                prayer: saintPrayer,
                saintName: snapshot.data?.saintOfTheDay,
                isLoading: snapshot.connectionState == ConnectionState.waiting,
                onTap: () => _openPrayer(context, saintPrayer),
              ),
              if (snapshot.data?.isDemo ?? true) ...[
                const SizedBox(height: 12),
                const DemoBanner(
                  title: 'Calendário de demonstração',
                  message:
                      'O catálogo local não identifica o santo de cada data. '
                      'Quando a fonte litúrgica informar um nome, a oração será '
                      'personalizada para esse santo.',
                ),
              ],
              const SizedBox(height: 26),
              const LiturgicalHeading('Orações tradicionais'),
              const SizedBox(height: 4),
              Text(
                'Preces da tradição católica para acompanhar o dia.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              for (final prayer in PrayerCatalog.traditional)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      key: Key('prayer_${prayer.id}'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 7,
                      ),
                      leading: const LiturgicalIcon(
                        Icons.auto_stories_outlined,
                      ),
                      title: Text(
                        prayer.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: Text(prayer.category),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                      onTap: () => _openPrayer(context, prayer),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SaintPrayerCard extends StatelessWidget {
  const _SaintPrayerCard({
    required this.prayer,
    required this.saintName,
    required this.isLoading,
    required this.onTap,
  });

  final CatholicPrayer prayer;
  final String? saintName;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = saintName?.trim() ?? '';
    final hasSaint =
        name.isNotEmpty &&
        !name.toLowerCase().contains('exemplo') &&
        !name.toLowerCase().contains('demonstra');

    return Card(
      color: colors.tertiaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('prayer_saint_of_the_day'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LiturgicalCross(color: colors.onTertiaryContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      hasSaint ? name : prayer.title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: colors.onTertiaryContainer),
                    ),
                  ),
                ],
              ),
              if (isLoading) ...[
                const SizedBox(height: 14),
                const LinearProgressIndicator(),
              ] else ...[
                const SizedBox(height: 12),
                Text(
                  prayer.text,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.readingStyle(context, 15).copyWith(
                    color: colors.onTertiaryContainer,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Rezar agora',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: colors.onTertiaryContainer,
                      size: 18,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PrayerDetailScreen extends StatelessWidget {
  const PrayerDetailScreen({
    super.key,
    required this.prayer,
    this.audioService,
    this.settings,
  });

  final CatholicPrayer prayer;
  final AudioService? audioService;
  final AppSettingsController? settings;

  List<AudioSegment> _buildAudioSegments() {
    final parts = prayer.text
        .split(RegExp(r'\n{2,}'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length <= 1) {
      return [
        AudioSegment(
          id: '${prayer.id}_full',
          label: prayer.title,
          text: '${prayer.title}. ${prayer.text}',
        ),
      ];
    }
    return [
      for (var i = 0; i < parts.length; i++)
        AudioSegment(
          id: '${prayer.id}_p$i',
          label: i == 0 ? prayer.title : 'Parte ${i + 1}',
          text: i == 0 ? '${prayer.title}. ${parts[i]}' : parts[i],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activeSettings = settings ?? AppSettingsScope.maybeOf(context);
    final activeAudio = audioService;

    Widget buildBody(double fontSize) {
      return LiturgicalPage(
        children: [
          Card(
            color: colors.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LiturgicalCross(color: colors.onTertiaryContainer),
                  const SizedBox(height: 16),
                  Text(
                    prayer.title,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: colors.onTertiaryContainer),
                  ),
                ],
              ),
            ),
          ),
          if (activeAudio != null && activeSettings != null) ...[
            const SizedBox(height: 16),
            AudioControlCard(
              audioService: activeAudio,
              settings: activeSettings,
              contentId: 'prayer_${prayer.id}',
              contentTitle: prayer.title,
              segments: _buildAudioSegments(),
            ),
            const SizedBox(height: 14),
            FontSizeControls(settings: activeSettings),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Text(
                prayer.text,
                style: AppTheme.readingStyle(context, fontSize),
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(prayer.category)),
      body: activeSettings == null
          ? buildBody(19)
          : ListenableBuilder(
              listenable: activeSettings,
              builder: (context, _) => buildBody(activeSettings.fontSize),
            ),
    );
  }
}
