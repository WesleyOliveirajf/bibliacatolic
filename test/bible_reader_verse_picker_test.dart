import 'package:estudo_biblico/app/app_settings.dart';
import 'package:estudo_biblico/app/app_theme.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/models/bible_models.dart';
import 'package:estudo_biblico/data/repositories/bible_repository.dart';
import 'package:estudo_biblico/features/bible/bible_reader_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

class _ReaderRepository implements BibleRepository {
  int chapterRequests = 0;
  bool emptyChapter = false;

  BibleEdition _edition(String id) => BibleEdition(
    id: id,
    name: 'Edição $id',
    shortName: id,
    canon: BibleCanon.catholic,
    bookCountLabel: '1 livro',
    description: '',
    licenseNote: '',
    textAvailable: true,
    books: const [
      BibleBook(
        id: 'jo',
        name: 'João',
        abbreviation: 'Jo',
        testament: 'NT',
        isDeuterocanonical: false,
        chapters: [
          BibleChapter(number: 1, verses: []),
          BibleChapter(number: 2, verses: []),
        ],
      ),
    ],
  );

  @override
  Future<BibleCatalog> fetchCatalog() async => BibleCatalog(
    isDemo: false,
    demoNotice: '',
    editions: [_edition('original'), _edition('alternativa')],
  );

  @override
  Future<BibleChapter> fetchChapter({
    required String editionId,
    required String bookId,
    required int chapterNumber,
  }) async {
    chapterRequests++;
    final numbers = emptyChapter
        ? <int>[]
        : editionId == 'alternativa'
        ? [1, 4]
        : chapterNumber == 2
        ? [2, 9]
        : List.generate(30, (index) => index + 1);
    return BibleChapter(
      number: chapterNumber,
      verses: [
        for (final number in numbers)
          BibleVerse(number: number, text: 'Texto do versículo $number. ' * 6),
      ],
    );
  }

  @override
  Future<List<BibleVerseHit>> searchVerses(
    String query, {
    String? editionId,
  }) async => [];
}

Future<void> _openReader(
  WidgetTester tester,
  _ReaderRepository repository,
  double width,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 852);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final settings = AppSettingsController();
  final audio = DeviceTtsAudioService(engine: FakeTtsEngine());
  addTearDown(settings.dispose);
  addTearDown(audio.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(AppThemeChoice.light),
      home: BibleReaderScreen(
        repository: repository,
        catalog: await repository.fetchCatalog(),
        initialEditionId: 'original',
        bookId: 'jo',
        initialChapterNumber: 1,
        settings: settings,
        audioService: audio,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _select(
  WidgetTester tester,
  String key,
  String label, {
  double scrollDelta = 200,
}) async {
  final field = find.byKey(Key(key));
  await tester.scrollUntilVisible(
    field,
    -300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text(label).hitTestable(),
    scrollDelta,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).hitTestable().last);
  await tester.pumpAndSettle();
}

void _expectSelectedVerse(WidgetTester tester, int chapter, int verse) {
  expect(
    find
        .descendant(
          of: find.byKey(const Key('selected_bible_verse')),
          matching: find.byKey(Key('bible_verse_jo_${chapter}_$verse')),
        )
        .hitTestable(),
    findsOneWidget,
  );
}

void main() {
  for (final width in [320.0, 393.0]) {
    testWidgets(
      'seleciona e acessa versículos repetidamente em $width pixels',
      (tester) async {
        final repository = _ReaderRepository();
        await _openReader(tester, repository, width);
        await _select(tester, 'reader_verse_selector', 'Versículo 25');
        _expectSelectedVerse(tester, 1, 25);

        await _select(
          tester,
          'reader_verse_selector',
          'Versículo 4',
          scrollDelta: -200,
        );
        _expectSelectedVerse(tester, 1, 4);

        await _select(
          tester,
          'reader_verse_selector',
          'Capítulo inteiro',
          scrollDelta: -200,
        );
        expect(find.byKey(const Key('selected_bible_verse')), findsNothing);
        expect(repository.chapterRequests, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('atualiza os versículos ao trocar capítulo ou edição', (
    tester,
  ) async {
    final repository = _ReaderRepository();
    await _openReader(tester, repository, 393);
    await _select(tester, 'reader_verse_selector', 'Versículo 25');
    await _select(tester, 'chapter_selector', 'Capítulo 2');

    final field = find.byKey(const Key('reader_verse_selector'));
    final dropdown = tester.widget<DropdownButtonFormField<int>>(field);
    expect(dropdown.initialValue, isNull);
    await _select(tester, 'reader_verse_selector', 'Versículo 9');
    _expectSelectedVerse(tester, 2, 9);

    final edition = find.byKey(const Key('reader_edition_alternativa'));
    await tester.scrollUntilVisible(
      edition,
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(edition);
    await tester.pumpAndSettle();
    expect(
      tester.widget<DropdownButtonFormField<int>>(field).initialValue,
      isNull,
    );
    await _select(tester, 'reader_verse_selector', 'Versículo 4');
    _expectSelectedVerse(tester, 2, 4);
    expect(repository.chapterRequests, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mantém o leitor desktop sem o novo seletor', (tester) async {
    final repository = _ReaderRepository();
    await _openReader(tester, repository, 600);
    for (final width in [600.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 852);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reader_verse_selector')), findsNothing);
      expect(find.byKey(const Key('chapter_selector')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('não oferece versículos quando o capítulo está vazio', (
    tester,
  ) async {
    await _openReader(tester, _ReaderRepository()..emptyChapter = true, 393);
    expect(find.byKey(const Key('reader_verse_selector')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
