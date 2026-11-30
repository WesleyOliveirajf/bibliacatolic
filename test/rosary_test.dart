import 'package:estudo_biblico/app/app_settings.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/features/prayers/rosary_catalog.dart';
import 'package:estudo_biblico/features/prayers/rosary_screen.dart';
import 'package:estudo_biblico/features/today/today_screen.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

void main() {
  test('RosaryCatalog escolhe os mistérios conforme o dia da semana', () {
    expect(
      RosaryCatalog.forDate(DateTime(2026, 11, 30)).mysterySet,
      RosaryMysterySet.joyful,
    );
    expect(
      RosaryCatalog.forDate(DateTime(2026, 12, 1)).mysterySet,
      RosaryMysterySet.sorrowful,
    );
    expect(
      RosaryCatalog.forDate(DateTime(2026, 12, 2)).mysterySet,
      RosaryMysterySet.glorious,
    );
    expect(
      RosaryCatalog.forDate(DateTime(2026, 12, 3)).mysterySet,
      RosaryMysterySet.luminous,
    );
    expect(
      RosaryCatalog.forDate(DateTime(2026, 12, 4)).mysterySet,
      RosaryMysterySet.sorrowful,
    );
    expect(
      RosaryCatalog.forDate(DateTime(2026, 12, 5)).mysterySet,
      RosaryMysterySet.joyful,
    );
    expect(
      RosaryCatalog.forDate(
        DateTime(2026, 12, 6),
        liturgicalSeason: 'Advento',
      ).mysterySet,
      RosaryMysterySet.joyful,
    );
    expect(
      RosaryCatalog.forDate(
        DateTime(2026, 6, 7),
        liturgicalSeason: 'Tempo Comum',
      ).mysterySet,
      RosaryMysterySet.glorious,
    );
  });

  testWidgets(
    'Tela Hoje oculta liturgia oficial à direita e abre o Terço do dia',
    (tester) async {
      final engine = FakeTtsEngine();
      final audio = DeviceTtsAudioService(engine: engine);
      final settings = AppSettingsController();
      final dependencies = AppDependencies.localDemo(audioService: audio);

      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TodayScreen(
              repository: dependencies.liturgyRepository,
              audioService: audio,
              settings: settings,
              referenceDate: DateTime(2026, 11, 30),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('today_official_liturgy_button')),
        findsNothing,
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('today_celebration_card'))).dy,
        closeTo(
          tester.getTopLeft(find.byKey(const Key('today_rosary_card'))).dy,
          1.0,
        ),
      );
      expect(find.byKey(const Key('today_rosary_image')), findsOneWidget);
      expect(find.text('Venha rezar o Terço'), findsOneWidget);
      expect(find.text('Mistérios Gozosos'), findsOneWidget);
      final asset = await rootBundle.load('assets/liturgy/terco.jpg');
      expect(asset.lengthInBytes, greaterThan(0));

      await tester.tap(find.byKey(const Key('today_rosary_button')));
      await tester.pumpAndSettle();

      expect(find.byType(RosaryScreen), findsOneWidget);
      expect(find.byKey(const Key('rosary_detail_image')), findsOneWidget);
      expect(find.text('Santo Terço'), findsOneWidget);
      expect(find.text('Mistérios Gozosos'), findsOneWidget);

      final firstMystery = find.byKey(const Key('rosary_mystery_1'));
      await tester.scrollUntilVisible(
        firstMystery,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(firstMystery, findsOneWidget);
      expect(
        find.text('A Anunciação do Anjo a Nossa Senhora'),
        findsOneWidget,
      );

      final listenButton = find.byKey(const Key('audio_listen_button'));
      await tester.scrollUntilVisible(
        listenButton,
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(listenButton);
      await tester.pumpAndSettle();
      await tester.tap(listenButton);
      await tester.pumpAndSettle();
      expect(engine.spokenTexts, isNotEmpty);

      final closing = find.byKey(const Key('rosary_closing_card'));
      await tester.scrollUntilVisible(
        closing,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(closing, findsOneWidget);
    },
  );
}
