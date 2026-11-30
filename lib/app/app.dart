import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../data/audio/ambient_audio_service.dart';
import '../data/sources/local_repositories.dart';
import '../shared/widgets/ambient_sound_controls.dart';
import 'app_settings.dart';
import 'app_shell.dart';
import 'app_theme.dart';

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
  late final AppDependencies _dependencies;
  late final AppSettingsController _settings;
  late final AmbientAudioController _ambientAudio;
  late final bool _ownsSettings;
  late final bool _ownsAmbientAudio;
  bool _ambientSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _dependencies = widget.dependencies ?? AppDependencies.localDemo();
    _ownsSettings = widget.settingsController == null;
    _settings = widget.settingsController ?? AppSettingsController.fromSaved();
    _ownsAmbientAudio = widget.ambientAudioController == null;
    _ambientAudio =
        widget.ambientAudioController ?? AmbientAudioController.fromSaved();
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
            title: 'Estudo Bíblico',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const _AppScrollBehavior(),
            theme: AppTheme.build(_settings.themeChoice),
            builder: (context, child) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  ?child,
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: SafeArea(
                      top: false,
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
