import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/app/app_shell.dart';
import 'package:estudo_biblico/data/audio/ambient_audio_service.dart';
import 'package:estudo_biblico/features/bible/bible_screen.dart';
import 'package:estudo_biblico/features/library/patristics_screen.dart';
import 'package:estudo_biblico/features/search/search_screen.dart';
import 'package:estudo_biblico/features/settings/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ambient_audio_test.dart' show FakeAmbientAudioPlayer;

void _setPhoneSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(360, 800),
    const Size(393, 852),
    const Size(430, 932),
    const Size(568, 320),
    const Size(599, 852),
  ]) {
    testWidgets(
      'navegação mobile cabe em $size e tem alvos de toque acessíveis',
      (tester) async {
        _setPhoneSize(tester, size);
        await tester.pumpWidget(const EstudoBiblicoApp());
        await tester.pumpAndSettle();

        final navigation = find.byKey(const Key('mobile_navigation'));
        expect(navigation, findsOneWidget);
        expect(find.byKey(const Key('mobile_header')), findsOneWidget);
        expect(
          find.byKey(const Key('floating_ambient_sound_button')),
          findsNothing,
        );
        expect(find.text('Papas'), findsNothing);

        final handle = tester.ensureSemantics();
        try {
          final header = find.byKey(const Key('mobile_header'));
          for (final key in ['top_search_button', 'top_settings_button']) {
            final button = find.byKey(Key(key));
            expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
            expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
            expect(
              tester.getRect(header).contains(tester.getCenter(button)),
              isTrue,
            );
          }
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        } finally {
          handle.dispose();
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('fonte a 200% mantém o cabeçalho e o menu Mais utilizáveis', (
    tester,
  ) async {
    _setPhoneSize(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const EstudoBiblicoApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    expect(find.text('Explorar'), findsOneWidget);
    final history = find.byKey(const Key('mobile_more_section_6'));
    await tester.ensureVisible(history);
    await tester.tap(history);
    await tester.pumpAndSettle();
    expect(find.text('História do catolicismo'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mais abre Patrística e preserva a seção ao cancelar o menu', (
    tester,
  ) async {
    _setPhoneSize(tester, const Size(393, 852));
    await tester.pumpWidget(const EstudoBiblicoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Patrística'));
    await tester.pumpAndSettle();
    expect(find.byType(PatristicsScreen), findsOneWidget);
    final pageState = tester.state(find.byType(AppShell));

    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(AppShell)), same(pageState));
    expect(find.byType(PatristicsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('redimensionar preserva a aba e o layout desktop existente', (
    tester,
  ) async {
    _setPhoneSize(tester, const Size(393, 852));
    await tester.pumpWidget(const EstudoBiblicoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bíblia'));
    await tester.pumpAndSettle();
    final bibleState = tester.state(find.byType(BibleScreen));
    final shellState = tester.state(find.byType(AppShell));

    for (final width in [600.0, 900.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byKey(const Key('mobile_header')), findsNothing);
      expect(find.byKey(const Key('top_theme_toggle_button')), findsOneWidget);
      expect(find.byKey(const Key('top_ambient_sound_button')), findsOneWidget);
      expect(
        find.byKey(const Key('floating_ambient_sound_button')),
        findsNothing,
      );
      for (final label in ['Papas', 'Patrística', 'História']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.state(find.byType(AppShell)), same(shellState));
      expect(tester.state(find.byType(BibleScreen)), same(bibleState));
      expect(tester.takeException(), isNull);
    }

    tester.view.physicalSize = const Size(393, 852);
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    expect(tester.state(find.byType(BibleScreen)), same(bibleState));
    expect(tester.takeException(), isNull);
  });

  testWidgets('busca e ajustes continuam acessíveis no cabeçalho mobile', (
    tester,
  ) async {
    _setPhoneSize(tester, const Size(393, 852));
    await tester.pumpWidget(const EstudoBiblicoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('top_search_button')));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('top_settings_button')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('som ativo cabe em 320 pixels com fonte a 200%', (tester) async {
    _setPhoneSize(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ambient = AmbientAudioController(player: FakeAmbientAudioPlayer());
    addTearDown(ambient.dispose);
    await ambient.selectSound(AmbientSound.meditation);
    await tester.pumpWidget(EstudoBiblicoApp(ambientAudioController: ambient));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mobile_ambient_sound_dock')), findsOneWidget);
    expect(
      find.byKey(const Key('floating_ambient_sound_trigger')).hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('floating_ambient_sound_stop')));
    await tester.pumpAndSettle();
    expect(ambient.isPlaying, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'som ativo reserva espaço e pode ser parado em páginas internas',
    (tester) async {
      _setPhoneSize(tester, const Size(393, 852));
      tester.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetPadding);
      final player = FakeAmbientAudioPlayer();
      final ambient = AmbientAudioController(player: player);
      addTearDown(ambient.dispose);
      await tester.pumpWidget(
        EstudoBiblicoApp(ambientAudioController: ambient),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mais'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mobile_more_ambient_sound')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ambient_sound_rain')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final dock = find.byKey(const Key('mobile_ambient_sound_dock'));
      final navigation = find.byType(NavigationBar);
      expect(dock, findsOneWidget);
      expect(player.activeSound, AmbientSound.rain);
      expect(
        tester.getBottomLeft(navigation).dy,
        lessThanOrEqualTo(tester.getTopLeft(dock).dy),
      );
      final shellState = tester.state(find.byType(AppShell));
      await tester.tap(find.byKey(const Key('top_settings_button')));
      await tester.pumpAndSettle();
      expect(dock, findsOneWidget);
      await tester.tap(find.byKey(const Key('floating_ambient_sound_stop')));
      await tester.pumpAndSettle();
      expect(dock, findsNothing);
      expect(player.activeSound, isNull);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(AppShell)), same(shellState));
      expect(tester.takeException(), isNull);
    },
  );
}
