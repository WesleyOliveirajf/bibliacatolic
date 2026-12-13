import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/features/bible/bible_reader_screen.dart';
import 'package:estudo_biblico/features/library/study_center_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

void main() {
  test('Catálogo do Centro de Estudos possui 3 trilhas, 12 lições, glossário e FAQs', () {
    expect(StudyCenterCatalog.tracks.length, 3);
    expect(StudyCenterCatalog.allLessonIds.length, 12);
    expect(
      StudyCenterCatalog.allLessonIds.toSet().length,
      StudyCenterCatalog.allLessonIds.length,
    );
    expect(StudyCenterCatalog.glossary.length, greaterThanOrEqualTo(15));
    expect(StudyCenterCatalog.faqs.length, greaterThanOrEqualTo(8));
  });

  testWidgets(
    'Centro de Estudos abre trilha, responde quiz, marca lição concluída e abre Bíblia',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final engine = FakeTtsEngine();
      final audio = DeviceTtsAudioService(engine: engine);

      await tester.pumpWidget(
        EstudoBiblicoApp(
          dependencies: AppDependencies.localDemo(audioService: audio),
          initialTab: 2,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('study_center_hero_card')), findsOneWidget);
      expect(find.text('0/12 lições'), findsOneWidget);

      // Abre a primeira trilha.
      final openTrack = find.byKey(
        const Key('study_track_open_como-ler-a-biblia'),
      );
      await tester.ensureVisible(openTrack);
      await tester.pumpAndSettle();
      await tester.tap(openTrack);
      await tester.pumpAndSettle();

      expect(find.text('Progresso: 0 de 4 concluídas'), findsOneWidget);

      // Abre a lição 1.
      await tester.tap(find.byKey(const Key('study_track_start_button')));
      await tester.pumpAndSettle();

      expect(find.text('Lição 1 de 4'), findsOneWidget);

      // Abre referência bíblica Gn 1,1 no leitor.
      final refChip = find.byKey(const Key('study_ref_Gn 1,1'));
      await tester.ensureVisible(refChip);
      await tester.pumpAndSettle();
      await tester.tap(refChip);
      await tester.pumpAndSettle();
      expect(find.byType(BibleReaderScreen), findsOneWidget);

      // Volta para a lição.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Responde à pergunta 1 do quiz (opção correta = índice 1: 73 livros).
      final opt = find.byKey(const Key('study_quiz_0_opt_1'));
      await tester.scrollUntilVisible(
        opt,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(opt);
      await tester.pumpAndSettle();
      await tester.tap(opt);
      await tester.pumpAndSettle();
      expect(find.textContaining('Correto!'), findsOneWidget);

      // Marca a lição como concluída.
      final completeBtn = find.byKey(const Key('study_toggle_complete_button'));
      await tester.scrollUntilVisible(
        completeBtn,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(completeBtn);
      await tester.pumpAndSettle();
      await tester.tap(completeBtn);
      await tester.pumpAndSettle();
      expect(find.text('Lição concluída'), findsOneWidget);

      // Volta para a trilha e confere o progresso atualizado.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Progresso: 1 de 4 concluídas'), findsOneWidget);
    },
  );

  testWidgets('Dicionário Católico e Perguntas da Fé filtram e pesquisam', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies.localDemo(),
        initialTab: 2,
      ),
    );
    await tester.pumpAndSettle();

    // Abre o Dicionário.
    await tester.tap(find.byKey(const Key('study_open_glossary_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('glossary_search_field')),
      'lectio',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('glossary_entry_lectio-divina')), findsOneWidget);
    expect(find.byKey(const Key('glossary_entry_alianca')), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Abre Perguntas da Fé.
    await tester.tap(find.byKey(const Key('study_open_faq_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('faq_search_field')),
      '73 livros',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('faq_card_faq-73-livros')), findsOneWidget);
  });
}
