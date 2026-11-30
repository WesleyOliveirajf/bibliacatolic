import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/features/bible/bible_reader_screen.dart';
import 'package:estudo_biblico/features/bible/bible_reference_navigator.dart';
import 'package:estudo_biblico/features/library/augustine_studies.dart';
import 'package:estudo_biblico/features/library/augustine_studies_screen.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

void main() {
  test(
    'Catálogo de Santo Agostinho possui 7 estudos completos e imagem válida',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final studies = AugustineStudiesCatalog.studies;
      expect(studies.length, 7);
      expect(studies.map((s) => s.id).toSet().length, studies.length);
      for (final study in studies) {
        expect(study.title, isNotEmpty);
        expect(study.latinTitle, isNotEmpty);
        expect(study.summary, isNotEmpty);
        expect(study.structure, isNotEmpty);
        expect(study.keyThemes, isNotEmpty);
        expect(study.studyParagraphs, isNotEmpty);
        expect(study.classicQuote, isNotEmpty);
        expect(study.scriptureRefs, isNotEmpty);
        expect(study.reflectionQuestion, isNotEmpty);
      }

      final asset = await rootBundle.load(AugustineStudiesCatalog.portraitAsset);
      expect(asset.lengthInBytes, greaterThan(0));
    },
  );

  testWidgets(
    'Biblioteca abre estudos de Santo Agostinho, filtra, pesquisa e lê com áudio',
    (tester) async {
      final engine = FakeTtsEngine();
      final audio = DeviceTtsAudioService(engine: engine);

      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        EstudoBiblicoApp(
          dependencies: AppDependencies.localDemo(audioService: audio),
          initialTab: 2,
        ),
      );
      await tester.pumpAndSettle();

      final openButton = find.byKey(const Key('library_open_augustine_button'));
      await tester.scrollUntilVisible(
        openButton,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(openButton);
      await tester.pumpAndSettle();
      await tester.tap(openButton);
      await tester.pumpAndSettle();

      expect(find.byType(AugustineStudiesScreen), findsOneWidget);
      expect(find.byKey(const Key('augustine_portrait_image')), findsOneWidget);
      expect(find.text('Confissões'), findsOneWidget);

      await tester.tap(find.byKey(const Key('augustine_filter_theology')));
      await tester.pumpAndSettle();
      expect(find.text('Sobre a Trindade'), findsOneWidget);
      expect(find.text('Confissões'), findsNothing);

      await tester.tap(find.byKey(const Key('augustine_filter_all')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('augustine_search')),
        'confissoes',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('augustine_study_confissoes')), findsOneWidget);
      expect(find.byKey(const Key('augustine_study_trindade')), findsNothing);

      await tester.tap(find.byKey(const Key('augustine_study_confissoes')));
      await tester.pumpAndSettle();

      expect(find.text('Estudo e síntese'), findsOneWidget);
      expect(find.textContaining('inquieto está o nosso coração'), findsOneWidget);

      final listenButton = find.byKey(const Key('audio_listen_button'));
      await tester.ensureVisible(listenButton);
      await tester.pumpAndSettle();
      await tester.tap(listenButton);
      await tester.pumpAndSettle();
      expect(engine.spokenTexts, isNotEmpty);

      final themeChip = find.byKey(const Key('augustine_theme_confissoes_2'));
      await tester.scrollUntilVisible(
        themeChip,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(themeChip);
      await tester.pumpAndSettle();
      await tester.tap(themeChip);
      await tester.pumpAndSettle();

      expect(find.textContaining('palácio interior'), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('augustine_theme_open_bible_Gn 1,1')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BibleReaderScreen), findsOneWidget);
      expect(find.byKey(const Key('bible_verse_gn_1_1')), findsOneWidget);
    },
  );

  test('ParsedBibleReference interpreta referências simples e intervalos', () {
    final single = ParsedBibleReference.tryParse('Gn 1,1');
    expect(single?.bookToken, 'Gn');
    expect(single?.chapterNumber, 1);
    expect(single?.verseNumber, 1);

    final range = ParsedBibleReference.tryParse('1Cor 12,12-27');
    expect(range?.bookToken, '1Cor');
    expect(range?.chapterNumber, 12);
    expect(range?.verseNumber, 12);

    final romans = ParsedBibleReference.tryParse('Rm 13,13-14');
    expect(romans?.bookToken, 'Rm');
    expect(romans?.chapterNumber, 13);
    expect(romans?.verseNumber, 13);
  });
}
