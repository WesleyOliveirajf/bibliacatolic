import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../data/sources/local_repositories.dart';
import 'app_settings.dart';
import 'app_shell.dart';
import 'app_theme.dart';

class EstudoBiblicoApp extends StatefulWidget {
  const EstudoBiblicoApp({
    super.key,
    this.dependencies,
    this.settingsController,
    this.initialTab = 0,
  });

  final AppDependencies? dependencies;
  final AppSettingsController? settingsController;
  final int initialTab;

  @override
  State<EstudoBiblicoApp> createState() => _EstudoBiblicoAppState();
}

class _EstudoBiblicoAppState extends State<EstudoBiblicoApp> {
  late final AppDependencies _dependencies;
  late final AppSettingsController _settings;
  late final bool _ownsSettings;

  @override
  void initState() {
    super.initState();
    _dependencies = widget.dependencies ?? AppDependencies.localDemo();
    _ownsSettings = widget.settingsController == null;
    _settings = widget.settingsController ?? AppSettingsController.fromSaved();
  }

  @override
  void dispose() {
    _dependencies.audioService.dispose();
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
            title: 'Estudo Bíblico',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const _AppScrollBehavior(),
            theme: AppTheme.build(_settings.themeChoice),
            home: AppShell(
              dependencies: _dependencies,
              settings: _settings,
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
