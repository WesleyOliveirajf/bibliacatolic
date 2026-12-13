import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../data/audio/ambient_audio_service.dart';
import '../data/audio/audio_service.dart';
import '../data/sources/local_repositories.dart';
import '../shared/widgets/ambient_sound_controls.dart';
import 'app_settings.dart';
import 'app_shell.dart';
import 'app_theme.dart';
import 'pt_br_material_localizations.dart';

class EstudoBiblicoApp extends StatefulWidget {
  const EstudoBiblicoApp({
    super.key,
    this.dependencies,
    this.settingsController,
    this.ambientAudioController,
    this.initialTab = 0,
  });

  final AppDependencies? dependencies;
  final AppSettingsController? settingsController;
  final AmbientAudioController? ambientAudioController;
  final int initialTab;

  @override
  State<EstudoBiblicoApp> createState() => _EstudoBiblicoAppState();
}

class _EstudoBiblicoAppState extends State<EstudoBiblicoApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final _PageRouteTracker _pageRoutes;
  late final AppDependencies _dependencies;
  late final AppSettingsController _settings;
  late final AmbientAudioController _ambientAudio;
  late final bool _ownsSettings;
  late final bool _ownsAmbientAudio;
  bool _ambientSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _pageRoutes = _PageRouteTracker(() {
      if (mounted) setState(() {});
    });
    _dependencies = widget.dependencies ?? AppDependencies.localDemo();
    _ownsSettings = widget.settingsController == null;
    _settings = widget.settingsController ?? AppSettingsController.fromSaved();
    _ownsAmbientAudio = widget.ambientAudioController == null;
    _ambientAudio =
        widget.ambientAudioController ?? AmbientAudioController.fromSaved();
    _dependencies.audioService.stateListenable.addListener(_syncAmbientDucking);
    _syncAmbientDucking();
  }

  void _syncAmbientDucking() {
    final isVoicePlaying =
        _dependencies.audioService.state.status == AudioPlaybackStatus.playing;
    _ambientAudio.setDucked(isVoicePlaying);
  }

  void _openAmbientSoundSheet() {
    if (_ambientSheetOpen) return;
    final navContext = _navigatorKey.currentContext;
    if (navContext == null) return;
    _ambientSheetOpen = true;
    showAmbientSoundSheet(navContext, _ambientAudio).whenComplete(() {
      _ambientSheetOpen = false;
    });
  }

  @override
  void dispose() {
    _dependencies.audioService.stateListenable.removeListener(
      _syncAmbientDucking,
    );
    _dependencies.audioService.dispose();
    if (_ownsAmbientAudio) {
      _ambientAudio.dispose();
    }
    if (_ownsSettings) {
      _settings.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        return AppSettingsScope(
          controller: _settings,
          child: MaterialApp(
            navigatorKey: _navigatorKey,
            navigatorObservers: [_pageRoutes],
            title: 'Estudo Bíblico',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const _AppScrollBehavior(),
            localizationsDelegates: const [PtBrMaterialLocalizations.delegate],
            theme: AppTheme.build(_settings.themeChoice),
            builder: (context, child) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final audioState = _dependencies.audioService.stateListenable;
                  if (constraints.maxWidth < AppShell.mobileBreakpoint) {
                    return ListenableBuilder(
                      listenable: Listenable.merge([_ambientAudio, audioState]),
                      builder: (context, _) {
                        final playback = audioState.value;
                        final showMiniPlayer =
                            playback.status == AudioPlaybackStatus.playing ||
                            playback.status == AudioPlaybackStatus.paused;
                        final hasDock =
                            _ambientAudio.isPlaying || showMiniPlayer;
                        return Column(
                          children: [
                            if (child != null)
                              Expanded(
                                child: MediaQuery.removePadding(
                                  context: context,
                                  removeBottom: hasDock,
                                  child: child,
                                ),
                              ),
                            if (showMiniPlayer)
                              Material(
                                color: Theme.of(context).colorScheme.surface,
                                child: SafeArea(
                                  top: false,
                                  bottom: !_ambientAudio.isPlaying,
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      6,
                                      12,
                                      6,
                                    ),
                                    child: _GlobalAudioMiniPlayer(
                                      audioService: _dependencies.audioService,
                                      playback: playback,
                                    ),
                                  ),
                                ),
                              ),
                            if (_ambientAudio.isPlaying)
                              Material(
                                key: const Key('mobile_ambient_sound_dock'),
                                color: Theme.of(context).colorScheme.surface,
                                child: SafeArea(
                                  top: false,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: TextButton.icon(
                                            key: const Key(
                                              'floating_ambient_sound_trigger',
                                            ),
                                            onPressed: _openAmbientSoundSheet,
                                            style: TextButton.styleFrom(
                                              minimumSize: const Size(48, 48),
                                            ),
                                            icon: Icon(
                                              ambientSoundIcon(
                                                _ambientAudio.sound,
                                              ),
                                            ),
                                            label: Text(
                                              '${_ambientAudio.sound.label} • ${_ambientAudio.volumePercent}%',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Semantics(
                                          label: 'Desligar som ambiente',
                                          child: IconButton.filledTonal(
                                            key: const Key(
                                              'floating_ambient_sound_stop',
                                            ),
                                            constraints: const BoxConstraints(
                                              minWidth: 48,
                                              minHeight: 48,
                                            ),
                                            onPressed: _ambientAudio.stop,
                                            icon: const Icon(
                                              Icons.stop_rounded,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    );
                  }
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ?child,
                      ValueListenableBuilder<AudioPlaybackState>(
                        valueListenable: audioState,
                        builder: (context, playback, _) {
                          final showMiniPlayer =
                              playback.status == AudioPlaybackStatus.playing ||
                              playback.status == AudioPlaybackStatus.paused;
                          if (!showMiniPlayer) return const SizedBox.shrink();
                          final maxMiniWidth = (constraints.maxWidth - 220)
                              .clamp(220.0, 360.0);
                          return Positioned(
                            left: 16,
                            bottom: 16,
                            child: SafeArea(
                              top: false,
                              right: false,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: maxMiniWidth,
                                ),
                                child: _GlobalAudioMiniPlayer(
                                  audioService: _dependencies.audioService,
                                  playback: playback,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      if (_pageRoutes.hasPushedPage)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: SafeArea(
                            bottom: false,
                            left: false,
                            child: AmbientSoundFloatingButton(
                              controller: _ambientAudio,
                              onOpenSheet: _openAmbientSoundSheet,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
            home: AppShell(
              dependencies: _dependencies,
              settings: _settings,
              ambientAudio: _ambientAudio,
              initialTab: widget.initialTab,
            ),
          ),
        );
      },
    );
  }
}

class _GlobalAudioMiniPlayer extends StatelessWidget {
  const _GlobalAudioMiniPlayer({
    required this.audioService,
    required this.playback,
  });

  final AudioService audioService;
  final AudioPlaybackState playback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isPlaying = playback.status == AudioPlaybackStatus.playing;
    final title = playback.contentTitle?.trim().isNotEmpty == true
        ? playback.contentTitle!
        : 'Leitura em áudio';
    final segmentInfo = playback.totalSegments > 0
        ? 'Trecho ${playback.currentSegmentIndex + 1}/${playback.totalSegments}'
        : '';
    final voiceName = playback.selectedVoice?.displayLabel;
    final subtitle = [
      if (segmentInfo.isNotEmpty) segmentInfo,
      if (voiceName != null && voiceName.isNotEmpty) voiceName,
    ].join(' • ');

    return Material(
      key: const Key('global_audio_mini_player'),
      color: colors.surfaceContainerHigh,
      elevation: 3,
      shadowColor: colors.shadow.withValues(alpha: 0.22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        child: Row(
          children: [
            Icon(
              isPlaying ? Icons.volume_up_rounded : Icons.pause_circle_outline,
              size: 20,
              color: colors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: isPlaying ? 'Pausar áudio' : 'Retomar áudio',
              child: IconButton(
                key: Key(
                  isPlaying
                      ? 'mini_audio_pause_button'
                      : 'mini_audio_resume_button',
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: isPlaying ? audioService.pause : audioService.resume,
                icon: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Parar áudio',
              child: IconButton(
                key: const Key('mini_audio_stop_button'),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: audioService.stop,
                icon: const Icon(Icons.stop_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Conta rotas de página para mostrar o som ambiente só quando o cabeçalho
/// do site não está visível. Diálogos não entram na conta.
class _PageRouteTracker extends NavigatorObserver {
  _PageRouteTracker(this._onChanged);

  final VoidCallback _onChanged;
  int _pages = 0;
  bool hasPushedPage = false;

  bool _isPage(Route<dynamic>? route) => route != null && route is! PopupRoute;

  void _note(int delta) {
    _pages = (_pages + delta).clamp(0, 99);
    final next = _pages > 1;
    if (next == hasPushedPage) return;
    hasPushedPage = next;
    WidgetsBinding.instance.addPostFrameCallback((_) => _onChanged());
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isPage(route)) _note(1);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isPage(route)) _note(-1);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isPage(route)) _note(-1);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    var delta = 0;
    if (_isPage(oldRoute)) delta--;
    if (_isPage(newRoute)) delta++;
    if (delta != 0) _note(delta);
  }
}

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.unknown,
  };
}
