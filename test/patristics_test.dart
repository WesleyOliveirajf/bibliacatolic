import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/features/library/church_father.dart';
import 'package:estudo_biblico/features/library/patristics_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

void main() {
  test('Todos os Padres da Patrística possuem biografia e imagem válida', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(PatristicsCatalog.fathers, hasLength(22));
    for (final father in PatristicsCatalog.fathers) {
      expect(father.name, isNotEmpty);
      expect(father.summary, isNotEmpty);
      expect(father.biography, isNotEmpty);
      expect(father.keyWorks, isNotEmpty);
      expect(
        (await rootBundle.load(father.imageAsset)).lengthInBytes,
        greaterThan(0),
        reason: father.imageAsset,
      );
    }
  });

  testWidgets(
    'Biblioteca abre Patrística, filtra, pesquisa sem acentos e abre biografia',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        EstudoBiblicoApp(
          initialTab: 2,
          dependencies: AppDependencies.localDemo(
            audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final openPatristics = find.byKey(const Key('open_patristics_button'));
      await tester.scrollUntilVisible(
        openPatristics,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(openPatristics);
      await tester.pumpAndSettle();
      await tester.tap(openPatristics);
      await tester.pumpAndSettle();

      expect(find.byType(PatristicsScreen), findsOneWidget);
      expect(find.text('22 Padres e Patriarcas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('patristics_filter_apostolic')));
      await tester.pumpAndSettle();
      expect(find.text('3 encontrados'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('patristics_search')),
        'inacio',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 encontrados'), findsOneWidget);

      final ignatiusCard = find.byKey(const Key('father_inacio-antioquia'));
      await tester.scrollUntilVisible(
        ignatiusCard,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(ignatiusCard);
      await tester.pumpAndSettle();
      await tester.tap(ignatiusCard);
      await tester.pumpAndSettle();

      expect(find.text('Santo Inácio de Antioquia'), findsOneWidget);
      final worksHeading = find.text('Principais obras');
      await tester.scrollUntilVisible(
        worksHeading,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(worksHeading, findsOneWidget);

      final quoteHeading = find.text('Pensamento patrístico');
      await tester.scrollUntilVisible(
        quoteHeading,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(quoteHeading, findsOneWidget);

      final footer = find.text('Criado por Wesley Oliveira');
      await tester.scrollUntilVisible(
        footer,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(footer, findsOneWidget);
    },
  );

  testWidgets('Aba Patrística aparece ao lado de Papas no menu e abre a lista', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies.localDemo(
          audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final popesTab = find.text('Papas');
    final patristicsTab = find.text('Patrística');
    expect(popesTab, findsOneWidget);
    expect(patristicsTab, findsOneWidget);
    expect(
      tester.getTopLeft(patristicsTab).dx,
      greaterThan(tester.getTopRight(popesTab).dx),
    );

    await tester.tap(patristicsTab);
    await tester.pumpAndSettle();

    expect(find.byType(PatristicsScreen), findsOneWidget);
    expect(find.text('Padres da Igreja e Patriarcas'), findsOneWidget);
    expect(find.text('22 Padres e Patriarcas'), findsOneWidget);
  });
}
