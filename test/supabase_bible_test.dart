import 'dart:convert';

import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/data/sources/supabase_bible_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _editionRow(String id, String title, bool available) => {
  'id': id,
  'title': title,
  'canon': available ? 'protestant_66' : 'catholic_73',
  'text_available': available,
  'license_name': null,
  'license_url': available ? 'https://example.org/licenca' : null,
  'source_url': 'https://example.org/$id',
  'attribution': available ? 'Atribuição da edição.' : null,
};

Map<String, dynamic> _bookRow(
  String code,
  String name,
  String abbreviation,
  int chapters,
) => {
  'edition_id': 'aberta',
  'book_code': code,
  'name': name,
  'abbreviation': abbreviation,
  'testament': 'old',
  'is_deuterocanonical': false,
  'chapter_count': chapters,
};

/// Responde como a API REST do Supabase, guardando os pedidos recebidos.
class _FakeDatabase {
  final requests = <http.Request>[];
  var failNext = false;

  late final repository = SupabaseBibleRepository(
    url: 'https://banco.exemplo',
    publishableKey: 'chave-publica',
    client: MockClient((request) async {
      requests.add(request);
      if (failNext) {
        failNext = false;
        return _json({'message': 'erro'}, 500);
      }
      final query = request.url.queryParameters;
      switch (request.url.pathSegments.last) {
        case 'text_editions':
          return _json([
            _editionRow('fechada', 'Edição Fechada', false),
            _editionRow('aberta', 'Edição Aberta', true),
            _editionRow('sem-livros', 'Edição sem livros importados', true),
          ]);
        case 'bible_books':
          return _json([
            _bookRow('Job', 'Jó', 'Jó', 42),
            _bookRow('John', 'João', 'Jo', 21),
          ]);
        default:
          final book = query['book_code']?.substring(3) ?? 'John';
          final chapter = int.parse(
            query['chapter_number']?.substring(3) ?? '3',
          );
          return _json([
            {
              'edition_id': 'aberta',
              'book_code': book,
              'chapter_number': chapter,
              'verse_number': 16,
              'verse_text': 'Texto de $book $chapter.',
            },
          ]);
      }
    }),
  );

  Map<String, String> get lastQuery => requests.last.url.queryParameters;
}

void main() {
  late _FakeDatabase database;

  setUp(() => database = _FakeDatabase());

  test(
    'o catálogo traz apenas edições com texto e livros importados',
    () async {
      final catalog = await database.repository.fetchCatalog();

      expect(catalog.isDemo, isFalse);
      expect(catalog.editions.map((e) => e.id), ['aberta']);
      expect(catalog.editions.first.books.last.chapters, hasLength(21));
      expect(catalog.editions.first.textAvailable, isTrue);
      expect(
        database.requests.first.url.queryParameters['text_available'],
        'eq.true',
      );
      expect(database.requests.first.headers['apikey'], 'chave-publica');

      await database.repository.fetchCatalog();
      expect(database.requests, hasLength(2));
    },
  );

  test('capítulo é pedido uma vez; falhas podem ser repetidas', () async {
    Future<void> load() => database.repository.fetchChapter(
      editionId: 'aberta',
      bookId: 'John',
      chapterNumber: 3,
    );

    database.failNext = true;
    await expectLater(load(), throwsA(isA<http.ClientException>()));
    await load();
    await load();

    expect(database.requests, hasLength(2));
    expect(database.lastQuery['book_code'], 'eq.John');
    expect(database.lastQuery['chapter_number'], 'eq.3');
  });

  test('"Jo" é João e "Jó" é Jó', () async {
    final john = await database.repository.searchVerses('Jo 3,16');
    expect(john.single.book.id, 'John');
    expect(database.lastQuery['verse_number'], 'eq.16');

    final job = await database.repository.searchVerses('Jó 3');
    expect(job.single.book.id, 'Job');
    expect(database.lastQuery.containsKey('verse_number'), isFalse);

    final byName = await database.repository.searchVerses('joao 3:16');
    expect(byName.single.book.id, 'John');
  });

  test('busca por palavra escapa curingas e ignora termos curtos', () async {
    await database.repository.searchVerses('100%_*');
    expect(database.lastQuery['verse_text'], r'ilike.*100\%\_ *');
    expect(database.lastQuery['limit'], '50');

    final calls = database.requests.length;
    expect(await database.repository.searchVerses('de'), isEmpty);
    expect(database.requests, hasLength(calls));
  });

  testWidgets('abre um capítulo do banco, avança e oculta fontes externas', (
    tester,
  ) async {
    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies.localDemo(
          audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
          bibleRepository: database.repository,
        ),
        initialTab: 1,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catálogo bíblico de demonstração'), findsNothing);
    expect(find.byKey(const Key('bible_edition_fechada')), findsNothing);
    final john = find.byKey(const Key('bible_book_aberta_John'));
    await tester.scrollUntilVisible(
      john,
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.tap(john);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bible_chapter_John_3')));
    await tester.pumpAndSettle();
    final scrollable = find.byType(Scrollable).hitTestable().first;
    await tester.scrollUntilVisible(
      find.text('Texto de John 3.'),
      200,
      scrollable: scrollable,
    );

    final next = find.byKey(const Key('next_chapter_bottom_button'));
    await tester.scrollUntilVisible(next, 200, scrollable: scrollable);
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'João 4'), findsOneWidget);

    expect(find.byKey(const Key('reader_edition_fechada')), findsNothing);
  });

  testWidgets('busca livro, capítulo e versículo no celular', (tester) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies.localDemo(
          audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
          bibleRepository: database.repository,
        ),
        initialTab: 1,
      ),
    );
    await tester.pumpAndSettle();

    Future<void> select(String fieldKey, String label) async {
      final field = find.byKey(Key(fieldKey));
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).hitTestable().last);
      await tester.pumpAndSettle();
    }

    await select('passage_book', 'João');
    await select('passage_chapter_John', '3');
    await select('passage_verse', '16');

    final open = find.byKey(const Key('open_bible_passage'));
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();

    final verse = find.byKey(const Key('bible_verse_John_3_16'));
    final selected = find.byKey(const Key('selected_bible_verse'));
    expect(
      find.descendant(of: selected, matching: verse).hitTestable(),
      findsOneWidget,
    );
    expect(
      database.requests.where(
        (request) => request.url.path.endsWith('/bible_verses'),
      ),
      hasLength(1),
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await select('passage_chapter_John', '4');
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'João 4'), findsOneWidget);
    expect(selected, findsNothing);
  });
}
