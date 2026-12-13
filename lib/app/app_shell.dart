import 'dart:async';

import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';

import '../data/audio/ambient_audio_service.dart';
import '../data/sources/local_repositories.dart';
import '../features/bible/bible_screen.dart';
import '../features/history/church_history_screen.dart';
import '../features/library/library_screen.dart';
import '../features/library/patristics_screen.dart';
import '../features/popes/popes_screen.dart';
import '../features/prayers/prayers_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/study_chat/study_chat_screen.dart';
import '../features/today/today_screen.dart';
import '../shared/widgets/ambient_sound_controls.dart';
import '../shared/widgets/liturgical_style.dart';
import '../shared/widgets/site_backdrop.dart';
import '../shared/widgets/study_assistant_button.dart';
import 'app_settings.dart';
import 'app_theme.dart';

class AppShell extends StatefulWidget {
  /// Mantém o layout atual do site a partir desta largura lógica.
  static const mobileBreakpoint = 600.0;

  const AppShell({
    super.key,
    required this.dependencies,
    required this.settings,
    this.ambientAudio,
    this.initialTab = 0,
  });

  final AppDependencies dependencies;
  final AppSettingsController settings;
  final AmbientAudioController? ambientAudio;
  final int initialTab;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _NavSection {
  const _NavSection({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _AppShellState extends State<AppShell> {
  static const _sections = [
    _NavSection(
      label: 'Hoje',
      icon: Icons.wb_sunny_outlined,
      selectedIcon: Icons.wb_sunny_rounded,
    ),
    _NavSection(
      label: 'Bíblia',
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book_rounded,
    ),
    _NavSection(
      label: 'Biblioteca',
      icon: Icons.local_library_outlined,
      selectedIcon: Icons.local_library_rounded,
    ),
    _NavSection(
      label: 'Orações',
      icon: Icons.volunteer_activism_outlined,
      selectedIcon: Icons.volunteer_activism_rounded,
    ),
    _NavSection(
      label: 'Papas',
      icon: Icons.account_balance_outlined,
      selectedIcon: Icons.account_balance_rounded,
    ),
    _NavSection(
      label: 'Patrística',
      icon: Icons.groups_outlined,
      selectedIcon: Icons.groups_rounded,
    ),
    _NavSection(
      label: 'História',
      icon: Icons.history_edu_outlined,
      selectedIcon: Icons.history_edu_rounded,
    ),
  ];
  static const _popesIndex = 4;
  static const _patristicsIndex = 5;
  late int _currentIndex;
  late final Set<int> _visitedTabs;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab.clamp(0, _sections.length - 1);
    _visitedTabs = {_currentIndex};
  }

  void _selectSection(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
      _visitedTabs.add(index);
    });
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchScreen(
          dependencies: widget.dependencies,
          settings: widget.settings,
          onNavigateToLibraryTab: () {
            if (mounted) _selectSection(2);
          },
        ),
      ),
    );
  }

  void _openStudyChat() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyChatScreen(
          bible: widget.dependencies.bibleRepository,
          library: widget.dependencies.libraryRepository,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settings: widget.settings,
          ambientAudio: widget.ambientAudio,
        ),
      ),
    );
  }

  void _openAmbientSound() {
    final controller = widget.ambientAudio;
    if (controller == null) return;
    showAmbientSoundSheet(context, controller);
  }

  Future<void> _openMobileMore() async {
    final selection = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  'Explorar',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                trailing: IconButton(
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
              for (var index = 4; index < _sections.length; index++)
                ListTile(
                  key: Key('mobile_more_section_$index'),
                  minVerticalPadding: 12,
                  selected: index == _currentIndex,
                  leading: Icon(_sections[index].icon),
                  title: Text(_sections[index].label),
                  onTap: () => Navigator.of(context).pop(index),
                ),
              const Divider(),
              if (widget.ambientAudio != null)
                ListTile(
                  key: const Key('mobile_more_ambient_sound'),
                  minVerticalPadding: 12,
                  leading: const Icon(Icons.headphones_outlined),
                  title: const Text('Som ambiente'),
                  onTap: () => Navigator.of(context).pop(-1),
                ),
              ListTile(
                minVerticalPadding: 12,
                leading: const Icon(Icons.tune_rounded),
                title: const Text('Aparência e leitura'),
                onTap: () => Navigator.of(context).pop(-2),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selection == null) return;
    switch (selection) {
      case -1:
        _openAmbientSound();
      case -2:
        _openSettings();
      default:
        _selectSection(selection);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget buildPage(int index) {
      if (!_visitedTabs.contains(index)) {
        return const SizedBox.shrink();
      }
      return switch (index) {
        0 => TodayScreen(
          repository: widget.dependencies.liturgyRepository,
          audioService: widget.dependencies.audioService,
          settings: widget.settings,
        ),
        1 => BibleScreen(
          repository: widget.dependencies.bibleRepository,
          audioService: widget.dependencies.audioService,
          settings: widget.settings,
        ),
        2 => LibraryScreen(
          repository: widget.dependencies.libraryRepository,
          bibleRepository: widget.dependencies.bibleRepository,
          audioService: widget.dependencies.audioService,
          settings: widget.settings,
        ),
        3 => PrayersScreen(
          repository: widget.dependencies.liturgyRepository,
          audioService: widget.dependencies.audioService,
          settings: widget.settings,
        ),
        4 => const PopesScreen(),
        5 => const PatristicsScreen(),
        _ => const ChurchHistoryScreen(),
      };
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < AppShell.mobileBreakpoint;
        return Scaffold(
          floatingActionButton: StudyAssistantButton(
            key: const Key('study_assistant_button'),
            onPressed: _openStudyChat,
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          bottomNavigationBar: mobile
              ? _NavigationLandmark(
                  child: NavigationBar(
                    key: const Key('mobile_navigation'),
                    selectedIndex: _currentIndex < 4 ? _currentIndex : 4,
                    labelTextStyle: const WidgetStatePropertyAll(
                      TextStyle(fontSize: 12, overflow: TextOverflow.ellipsis),
                    ),
                    onDestinationSelected: (index) {
                      if (index == 4) {
                        _openMobileMore();
                      } else {
                        _selectSection(index);
                      }
                    },
                    destinations: [
                      for (final section in _sections.take(4))
                        NavigationDestination(
                          icon: Icon(section.icon),
                          selectedIcon: Icon(section.selectedIcon),
                          label: section.label,
                        ),
                      const NavigationDestination(
                        icon: Icon(Icons.more_horiz_rounded),
                        label: 'Mais',
                      ),
                    ],
                  ),
                )
              : null,
          body: SafeArea(
            bottom: !mobile,
            child: Column(
              children: [
                RepaintBoundary(
                  child: mobile
                      ? _MobileHeader(
                          onHome: () => _selectSection(0),
                          onSearch: _openSearch,
                          onSettings: _openSettings,
                        )
                      : _SiteHeader(
                          sections: _sections,
                          selectedIndex: _currentIndex,
                          themeChoice: widget.settings.themeChoice,
                          ambientAudio: widget.ambientAudio,
                          onSelect: _selectSection,
                          onToggleTheme: widget.settings.toggleLightDark,
                          onSelectTheme: widget.settings.setThemeChoice,
                          onAmbientSound: _openAmbientSound,
                          onSearch: _openSearch,
                          onSettings: _openSettings,
                        ),
                ),
                Expanded(
                  child: Semantics(
                    role: SemanticsRole.main,
                    container: true,
                    explicitChildNodes: true,
                    label: _sections[_currentIndex].label,
                    child: SiteBackdrop(
                      child: IndexedStack(
                        index: _currentIndex,
                        sizing: StackFit.expand,
                        children: [
                          for (var index = 0; index < _sections.length; index++)
                            ExcludeFocus(
                              excluding: index != _currentIndex,
                              child: RepaintBoundary(
                                child: Center(
                                  child: SizedBox(
                                    width:
                                        index == 0 ||
                                            index == _popesIndex ||
                                            index == _patristicsIndex
                                        ? 1240
                                        : 1020,
                                    height: double.infinity,
                                    child: buildPage(index),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MobileHeader extends StatelessWidget {
  const _MobileHeader({
    required this.onHome,
    required this.onSearch,
    required this.onSettings,
  });

  final VoidCallback onHome;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('mobile_header'),
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: _BrandButton(
                  compact: true,
                  showTagline: false,
                  onTap: onHome,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              key: const Key('top_search_button'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Buscar',
              onPressed: onSearch,
              icon: const Icon(Icons.search_rounded),
            ),
            IconButton(
              key: const Key('top_settings_button'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Ajustes',
              onPressed: onSettings,
              icon: const Icon(Icons.tune_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _SiteHeader extends StatelessWidget {
  const _SiteHeader({
    required this.sections,
    required this.selectedIndex,
    required this.themeChoice,
    required this.ambientAudio,
    required this.onSelect,
    required this.onToggleTheme,
    required this.onSelectTheme,
    required this.onAmbientSound,
    required this.onSearch,
    required this.onSettings,
  });

  final List<_NavSection> sections;
  final int selectedIndex;
  final AppThemeChoice themeChoice;
  final AmbientAudioController? ambientAudio;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleTheme;
  final ValueChanged<AppThemeChoice> onSelectTheme;
  final VoidCallback onAmbientSound;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.9),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Filete litúrgico discreto no topo (bordô -> dourado -> bordô).
          Container(
            height: 2.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colors.primary.withValues(alpha: 0.85),
                  colors.tertiary.withValues(alpha: 0.9),
                  colors.primary.withValues(alpha: 0.85),
                ],
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(14);
                  final scaleFactor = (textScale / 14).clamp(1.0, 2.0);
                  final wide = constraints.maxWidth >= 900 * scaleFactor;
                  final singleRowNav =
                      constraints.maxWidth >= 1120 * scaleFactor;
                  final showTagline =
                      constraints.maxWidth >= 1060 * scaleFactor;

                  final brand = _BrandButton(
                    compact: !wide,
                    showTagline: showTagline,
                    onTap: () => onSelect(0),
                  );

                  final navTabs = [
                    for (var index = 0; index < sections.length; index++)
                      _NavPillButton(
                        section: sections[index],
                        selected: index == selectedIndex,
                        compact: !wide,
                        onTap: () => onSelect(index),
                      ),
                  ];

                  final desktopNav = Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh.withValues(
                        alpha: 0.65,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: colors.outlineVariant.withValues(alpha: 0.75),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < navTabs.length; i++) ...[
                          if (i > 0) const SizedBox(width: 2),
                          navTabs[i],
                        ],
                      ],
                    ),
                  );

                  final mobileNav = Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _NavigationLandmark(
                      child: Wrap(spacing: 5, runSpacing: 5, children: navTabs),
                    ),
                  );

                  final actions = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SearchActionButton(
                        key: const Key('top_search_button'),
                        wide: wide,
                        onPressed: onSearch,
                      ),
                      if (ambientAudio != null) ...[
                        SizedBox(width: wide ? 8 : 6),
                        AmbientSoundHeaderButton(
                          key: const Key('top_ambient_sound_button'),
                          controller: ambientAudio!,
                          wide: wide,
                          onPressed: onAmbientSound,
                        ),
                      ],
                      SizedBox(width: wide ? 8 : 6),
                      _ThemeToggleActionButton(
                        key: const Key('top_theme_toggle_button'),
                        wide: wide,
                        themeChoice: themeChoice,
                        onPressed: onToggleTheme,
                        onSelectTheme: onSelectTheme,
                      ),
                      SizedBox(width: wide ? 8 : 6),
                      _SettingsActionButton(
                        key: const Key('top_settings_button'),
                        onPressed: onSettings,
                      ),
                    ],
                  );

                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: wide ? 12 : 5,
                          ),
                          child: Row(
                            children: [
                              Flexible(
                                flex: wide ? 0 : 1,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: brand,
                                ),
                              ),
                              if (singleRowNav) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: _NavigationLandmark(
                                        child: desktopNav,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ] else if (wide)
                                const Spacer()
                              else
                                const SizedBox(width: 8),
                              actions,
                            ],
                          ),
                        ),
                        if (wide && !singleRowNav)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _NavigationLandmark(child: desktopNav),
                              ),
                            ),
                          ),
                        if (!wide) mobileNav,
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandButton extends StatelessWidget {
  const _BrandButton({
    required this.compact,
    required this.showTagline,
    required this.onTap,
  });

  final bool compact;
  final bool showTagline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.fromLTRB(2, compact ? 2 : 4, 10, compact ? 2 : 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: compact ? 34 : 38,
                height: compact ? 36 : 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.primary,
                      Color.lerp(colors.primary, colors.tertiary, 0.28) ??
                          colors.primary,
                    ],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                    bottom: Radius.circular(10),
                  ),
                  border: Border.all(
                    color: colors.tertiary.withValues(alpha: 0.4),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.22),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: LiturgicalCross(color: colors.onPrimary),
              ),
              const SizedBox(width: 11),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estudo Bíblico',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (showTagline) ...[
                      const SizedBox(height: 2),
                      Text(
                        'LITURGIA • ESCRITURA • TRADIÇÃO',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9.5,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w600,
                          color: colors.tertiary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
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

class _NavPillButton extends StatelessWidget {
  const _NavPillButton({
    required this.section,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final _NavSection section;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final foreground = selected ? colors.onPrimary : colors.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 11,
              vertical: compact ? 4 : 8,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? colors.primary
                  : compact
                  ? colors.surfaceContainerHigh.withValues(alpha: 0.65)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: !selected && compact
                  ? Border.all(
                      color: colors.outlineVariant.withValues(alpha: 0.7),
                    )
                  : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.24),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? section.selectedIcon : section.icon,
                  size: compact ? 14 : 17,
                  color: foreground,
                ),
                SizedBox(width: compact ? 4 : 5),
                Text(
                  section.label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: compact ? 12 : null,
                    color: foreground,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchActionButton extends StatelessWidget {
  const _SearchActionButton({
    super.key,
    required this.wide,
    required this.onPressed,
  });

  final bool wide;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (wide) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.onSurface,
          backgroundColor: colors.surface,
          side: BorderSide(color: colors.outlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        icon: Icon(Icons.search_rounded, size: 18, color: colors.primary),
        label: Text(
          'Buscar',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return IconButton(
      tooltip: 'Buscar',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerHigh.withValues(alpha: 0.75),
        foregroundColor: colors.onSurface,
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.8)),
      ),
      icon: const Icon(Icons.search_rounded, size: 20),
    );
  }
}

class _ThemeToggleActionButton extends StatefulWidget {
  const _ThemeToggleActionButton({
    super.key,
    required this.wide,
    required this.themeChoice,
    required this.onPressed,
    required this.onSelectTheme,
  });

  final bool wide;
  final AppThemeChoice themeChoice;
  final VoidCallback onPressed;
  final ValueChanged<AppThemeChoice> onSelectTheme;

  @override
  State<_ThemeToggleActionButton> createState() =>
      _ThemeToggleActionButtonState();
}

class _ThemeToggleActionButtonState extends State<_ThemeToggleActionButton> {
  final _layerLink = LayerLink();
  final _overlayController = OverlayPortalController();
  Timer? _closeTimer;
  bool _hoveringButton = false;
  bool _hoveringMenu = false;

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  void _showMenu() {
    _closeTimer?.cancel();
    if (!_overlayController.isShowing) {
      _overlayController.show();
    }
  }

  void _hideMenuNow() {
    _closeTimer?.cancel();
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
  }

  void _scheduleClose() {
    _closeTimer?.cancel();
    _closeTimer = Timer(const Duration(milliseconds: 160), () {
      if (!mounted || _hoveringButton || _hoveringMenu) return;
      if (_overlayController.isShowing) {
        _overlayController.hide();
      }
    });
  }

  IconData _iconFor(AppThemeChoice choice) => switch (choice) {
    AppThemeChoice.light => Icons.light_mode_outlined,
    AppThemeChoice.sepia => Icons.auto_stories_outlined,
    AppThemeChoice.dark => Icons.dark_mode_outlined,
  };

  Color _swatchFor(AppThemeChoice choice) => switch (choice) {
    AppThemeChoice.light => AppTheme.originalLightSurface,
    AppThemeChoice.sepia => AppTheme.originalSepiaSurface,
    AppThemeChoice.dark => AppTheme.originalDarkSurface,
  };

  Color _swatchBorderFor(AppThemeChoice choice) => switch (choice) {
    AppThemeChoice.light => const Color(0xFFD5C6B3),
    AppThemeChoice.sepia => const Color(0xFFC5A87D),
    AppThemeChoice.dark => const Color(0xFF6B555B),
  };

  Widget _buildHoverMenu(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CompositedTransformFollower(
      link: _layerLink,
      showWhenUnlinked: false,
      targetAnchor: Alignment.bottomRight,
      followerAnchor: Alignment.topRight,
      child: Align(
        alignment: Alignment.topRight,
        child: MouseRegion(
          onEnter: (_) {
            _hoveringMenu = true;
            _closeTimer?.cancel();
          },
          onExit: (_) {
            _hoveringMenu = false;
            _scheduleClose();
          },
          child: Padding(
            // Ponte invisível de 6px entre o botão e o cartão para o mouse não
            // fechar o menu ao descer.
            padding: const EdgeInsets.only(top: 6),
            child: Material(
              key: const Key('top_theme_hover_menu'),
              color: colors.surfaceContainerLow,
              elevation: 6,
              shadowColor: colors.shadow.withValues(alpha: 0.22),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: 176,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
                        child: Text(
                          'Cor do tema',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      for (final choice in AppThemeChoice.values)
                        _ThemeMenuOption(
                          key: Key('top_theme_option_${choice.name}'),
                          label: choice.label,
                          icon: _iconFor(choice),
                          swatchColor: _swatchFor(choice),
                          swatchBorderColor: _swatchBorderFor(choice),
                          selected: widget.themeChoice == choice,
                          onTap: () {
                            widget.onSelectTheme(choice);
                            _hideMenuNow();
                          },
                        ),
                    ],
                  ),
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
    final icon = _iconFor(widget.themeChoice);
    final label = widget.themeChoice.label;
    final tooltip =
        'Tema: $label (passe o mouse para ver Claro, Sépia e Escuro)';

    final Widget trigger;
    if (widget.wide) {
      trigger = OutlinedButton(
        onPressed: widget.onPressed,
        onLongPress: _showMenu,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.onSurface,
          backgroundColor: colors.surface,
          side: BorderSide(color: colors.outlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: colors.tertiary),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      );
    } else {
      trigger = GestureDetector(
        onLongPress: _showMenu,
        child: IconButton(
          tooltip: tooltip,
          onPressed: widget.onPressed,
          style: IconButton.styleFrom(
            backgroundColor: colors.surfaceContainerHigh.withValues(
              alpha: 0.75,
            ),
            foregroundColor: colors.onSurface,
            side: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.8),
            ),
          ),
          icon: Icon(icon, size: 20),
        ),
      );
    }

    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: _buildHoverMenu,
      child: CompositedTransformTarget(
        link: _layerLink,
        child: MouseRegion(
          onEnter: (_) {
            _hoveringButton = true;
            _showMenu();
          },
          onExit: (_) {
            _hoveringButton = false;
            _scheduleClose();
          },
          child: trigger,
        ),
      ),
    );
  }
}

class _ThemeMenuOption extends StatelessWidget {
  const _ThemeMenuOption({
    super.key,
    required this.label,
    required this.icon,
    required this.swatchColor,
    required this.swatchBorderColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color swatchColor;
  final Color swatchBorderColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: selected ? colors.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: swatchColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: swatchBorderColor, width: 1.5),
                ),
              ),
              const SizedBox(width: 9),
              Icon(
                icon,
                size: 16,
                color: selected ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                  ),
                ),
              ),
              if (selected)
                Icon(Icons.check_rounded, size: 16, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsActionButton extends StatelessWidget {
  const _SettingsActionButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return IconButton(
      tooltip: 'Ajustes',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerHigh.withValues(alpha: 0.75),
        foregroundColor: colors.onSurface,
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.8)),
      ),
      icon: const Icon(Icons.tune_rounded, size: 20),
    );
  }
}

/// Vira `<nav>` na web e permite ao leitor de tela saltar direto para o menu.
class _NavigationLandmark extends StatelessWidget {
  const _NavigationLandmark({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    role: SemanticsRole.navigation,
    container: true,
    explicitChildNodes: true,
    label: 'Navegação principal',
    child: child,
  );
}
