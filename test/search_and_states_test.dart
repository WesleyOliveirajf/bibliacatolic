import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/app/app_theme.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/models/bible_models.dart';
import 'package:estudo_biblico/data/models/library_models.dart';
import 'package:estudo_biblico/data/models/liturgy_models.dart';
import 'package:estudo_biblico/data/models/search_models.dart';
import 'package:estudo_biblico/data/repositories/bible_repository.dart';
import 'package:estudo_biblico/data/repositories/library_repository.dart';
import 'package:estudo_biblico/data/repositories/liturgy_repository.dart';
import 'package:estudo_biblico/data/repositories/search_repository.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_tts_engine.dart';

import 'package:material_ui/material_ui.dart';

class _EmptyLiturgyRepository implements LiturgyRepository {
  @override
  Future<LiturgicalDay?> fetchDay(DateTime date) async => null;
}

class _FailingLiturgyRepository implements LiturgyRepository {
  @override
  Future<LiturgicalDay?> fetchDay(DateTime date) async {
    throw Exception('Falha simulada de leitura');
  }
}

class _StubBibleRepository implements BibleRepository {
  @override
  Future<BibleCatalog> fetchCatalog() async =>
      const BibleCatalog(isDemo: true, demoNotice: 'Demo', editions: []);

  @override
  Future<BibleChapter> fetchChapter({
    required String editionId,
    required String bookId,
    required int chapterNumber,
  }) async => throw UnimplementedError();

  @override
  Future<List<BibleVerseHit>> searchVerses(String query) async => const [];
}

class _StubLibraryRepository implements LibraryRepository {
  @override
  Future<LibraryCatalog> fetchCatalog() async =>
      const LibraryCatalog(isDemo: true, demoNotice: 'Demo', collections: []);

  @override
  Future<List<CatechismEntry>> fetchCatechismEntries({
    required String editionId,
    required String sectionCode,
  }) async => const [];

  @override
  Future<List<CatechismEntry>> searchCatechism({
    required String editionId,
    required String query,
  }) async => const [];
}

class _StubSearchRepository implements SearchRepository {
  @override
  Future<List<SearchResult>> search(
    String query, {
    SearchScope scope = SearchScope.all,
  }) async => const [];
}

void main() {
  testWidgets('Busca local no topo encontra referência Jo 3,16 e abre leitor', (
    tester,
  ) async {
    await tester.pumpWidget(const EstudoBiblicoApp());
    await tester.pumpAndSettle();

    // Acesso à busca pelo topo (sem aba extra).
    await tester.tap(find.byKey(const Key('top_search_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('search_input_field')),
      'Jo 3,16',
    );
    await tester.pumpAndSettle();

    final resultTile = find.byKey(
      const Key('search_result_catolico-demo:jo:3:16'),
    );
    expect(resultTile, findsOneWidget);

    await tester.tap(resultTile);
    await tester.pumpAndSettle();

    final verseFinder = find.byKey(const Key('bible_verse_jo_3_16'));
    expect(
      find
          .descendant(
            of: find.byKey(const Key('selected_bible_verse')),
            matching: verseFinder,
          )
          .hitTestable(),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      verseFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(verseFinder, findsOneWidget);
  });

  testWidgets('Biblioteca informativa e Ajustes no topo', (tester) async {
    await tester.pumpWidget(const EstudoBiblicoApp());
    await tester.pumpAndSettle();

    // Aba Biblioteca.
    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();
    expect(find.text('Catecismo da Igreja Católica (CIC)'), findsOneWidget);
    final augustine = find.text('Santo Agostinho');
    await tester.scrollUntilVisible(
      augustine,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(augustine, findsOneWidget);

    // Ajustes pelo topo.
    await tester.tap(find.byKey(const Key('top_settings_button')));
    await tester.pumpAndSettle();
    expect(find.text('Leitura e aparência (funcionais)'), findsOneWidget);
    final plannedControls = find.text(
      'Controles planejados (ainda não funcionais)',
    );
    await tester.scrollUntilVisible(
      plannedControls,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(plannedControls, findsOneWidget);
  });

  testWidgets(
    'Tela Hoje exibe estado sem conteúdo sem substituir por data antiga',
    (tester) async {
      final dependencies = AppDependencies(
        liturgyRepository: _EmptyLiturgyRepository(),
        bibleRepository: _StubBibleRepository(),
        libraryRepository: _StubLibraryRepository(),
        searchRepository: _StubSearchRepository(),
        audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
      );

      await tester.pumpWidget(EstudoBiblicoApp(dependencies: dependencies));
      await tester.pumpAndSettle();

      expect(
        find.text('Sem conteúdo litúrgico para esta data'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Tela Hoje exibe erro recuperável com ação Tentar novamente', (
    tester,
  ) async {
    final dependencies = AppDependencies(
      liturgyRepository: _FailingLiturgyRepository(),
      bibleRepository: _StubBibleRepository(),
      libraryRepository: _StubLibraryRepository(),
      searchRepository: _StubSearchRepository(),
      audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
    );

    await tester.pumpWidget(EstudoBiblicoApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar a tela Hoje'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets(
    'Fundo católico suave é exibido e permite voltar à cor sólida original',
    (tester) async {
      await tester.pumpWidget(const EstudoBiblicoApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('site_backdrop_image')), findsOneWidget);

      await tester.tap(find.byKey(const Key('top_settings_button')));
      await tester.pumpAndSettle();

      final settingsScrollable = find.byType(Scrollable).last;
      final solidChip = find.byKey(const Key('background_style_solidColor'));
      await tester.scrollUntilVisible(
        solidChip,
        120,
        scrollable: settingsScrollable,
      );
      await tester.ensureVisible(solidChip);
      await tester.pumpAndSettle();
      await tester.tap(solidChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('site_backdrop_image')), findsNothing);

      final imageChip = find.byKey(const Key('background_style_sacredImage'));
      await tester.ensureVisible(imageChip);
      await tester.pumpAndSettle();
      await tester.tap(imageChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('site_backdrop_image')), findsOneWidget);
    },
  );

  testWidgets(
    'Botão no topo e Ajustes alternam entre tema claro e escuro',
    (tester) async {
      await tester.pumpWidget(const EstudoBiblicoApp());
      await tester.pumpAndSettle();

      MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app().theme?.brightness, Brightness.light);

      await tester.tap(find.byKey(const Key('top_theme_toggle_button')));
      await tester.pumpAndSettle();
      expect(app().theme?.brightness, Brightness.dark);

      await tester.tap(find.byKey(const Key('top_theme_toggle_button')));
      await tester.pumpAndSettle();
      expect(app().theme?.brightness, Brightness.light);

      await tester.tap(find.byKey(const Key('top_settings_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('theme_choice_dark')));
      await tester.pumpAndSettle();
      expect(app().theme?.brightness, Brightness.dark);

      await tester.tap(find.byKey(const Key('theme_choice_light')));
      await tester.pumpAndSettle();
      expect(app().theme?.brightness, Brightness.light);
    },
  );

  testWidgets(
    'Passar o mouse sobre o botão de tema exibe Claro, Sépia e Escuro',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const EstudoBiblicoApp());
      await tester.pumpAndSettle();

      final themeButton = find.byKey(const Key('top_theme_toggle_button'));
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);

      await gesture.moveTo(tester.getCenter(themeButton));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('top_theme_hover_menu')), findsOneWidget);
      expect(find.byKey(const Key('top_theme_option_light')), findsOneWidget);
      expect(find.byKey(const Key('top_theme_option_sepia')), findsOneWidget);
      expect(find.byKey(const Key('top_theme_option_dark')), findsOneWidget);

      await tester.tap(find.byKey(const Key('top_theme_option_sepia')));
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme?.scaffoldBackgroundColor, AppTheme.originalSepiaSurface);
      expect(
        find.descendant(of: themeButton, matching: find.text('Sépia')),
        findsOneWidget,
      );
    },
  );
}
