import 'dart:async';
import 'dart:convert';

import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/app/app_settings.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/audio/spoken_text.dart';
import 'package:estudo_biblico/data/models/search_models.dart';
import 'package:estudo_biblico/data/models/liturgy_models.dart';
import 'package:estudo_biblico/data/sources/gospel_reflection_source.dart';
import 'package:estudo_biblico/data/sources/local_demo_data_source.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/data/sources/remote_liturgy_repository.dart';
import 'package:estudo_biblico/features/today/today_screen.dart';
import 'package:estudo_biblico/features/today/reflection_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

// Textos fictícios: os testes não reproduzem o Lecionário.
Map<String, dynamic> _payload({String date = '30/11/2026'}) => {
  'data': date,
  'liturgia': 'Festa de teste',
  'cor': 'Vermelho',
  'leituras': {
    'primeiraLeitura': [
      {'referencia': 'Rm 1', 'titulo': 'Primeira de teste', 'texto': 'Um.'},
    ],
    'salmo': [
      {'referencia': 'Sl 1', 'refrao': 'Refrão de teste', 'texto': 'A.\nB.'},
    ],
    'segundaLeitura': <Object>[],
    'evangelho': [
      {'referencia': 'Mt 1', 'titulo': 'Evangelho A', 'texto': 'Dois.'},
      {'referencia': 'Mt 2', 'titulo': 'Evangelho B', 'texto': 'Três.'},
    ],
    'extras': [
      {'tipo': 'Terceira Leitura', 'titulo': 'Extra', 'texto': 'Quatro.'},
    ],
  },
};

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

class _FixedReflections extends GospelReflectionSource {
  _FixedReflections(this.reflection);

  final DailyReflection reflection;

  @override
  Future<DailyReflection?> load(DateTime date) async => reflection;
}

class _ControlledReflections extends GospelReflectionSource {
  _ControlledReflections(this.loader);

  final Future<DailyReflection?> Function(DateTime) loader;
  int calls = 0;

  @override
  Future<DailyReflection?> load(DateTime date) {
    calls++;
    return loader(date);
  }
}

DailyReflection _reflection(String title) => DailyReflection.fromJson({
  'id': title,
  'title': title,
  'anchorReference': 'Mt 1',
  'anchorExcerpt': 'Dois.',
  'body': 'Uma meditação de teste sobre o Evangelho.',
});

Widget _today(
  RemoteLiturgyRepository repository,
  DateTime date,
  AppSettingsController settings,
  DeviceTtsAudioService audio,
) => MaterialApp(
  home: Scaffold(
    body: TodayScreen(
      repository: repository,
      referenceDate: date,
      settings: settings,
      audioService: audio,
    ),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final date = DateTime(2026, 11, 30, 18, 45);

  RemoteLiturgyRepository repository(MockClientHandler handler) =>
      RemoteLiturgyRepository(
        LocalDemoDataSource(),
        client: MockClient(handler),
      );

  test('pede a data exata e converte as leituras em ordem', () async {
    late Uri requested;
    final day = (await repository((request) async {
      requested = request.url;
      return _json(_payload());
    }).fetchDay(date))!;

    expect(requested.path, '/v2/');
    expect(requested.queryParameters, {
      'dia': '30',
      'mes': '11',
      'ano': '2026',
    });
    expect(day.isDemo, isFalse);
    expect(day.isReflectionDemo, isFalse);
    expect(day.celebrationTitle, 'Festa de teste');
    expect(day.liturgicalColorHex, '#A42C32');
    expect(day.liturgicalSeason, 'Advento');
    expect(day.sourceNotice, isNotEmpty);
    expect(day.readings.map((reading) => reading.kind), [
      '1ª Leitura',
      'Salmo Responsorial',
      'Terceira Leitura',
      'Evangelho (1 de 2)',
      'Evangelho (2 de 2)',
    ]);
    expect(day.readings[1].paragraphs, ['Refrão: Refrão de teste', 'A.', 'B.']);
    expect(day.readings.map((r) => r.id).toSet(), hasLength(5));
  });

  test(
    'usa a reflexão gerada a partir do evangelho quando o servidor responde',
    () async {
      final day = (await RemoteLiturgyRepository(
        LocalDemoDataSource(),
        client: MockClient((_) async => _json(_payload())),
        reflections: _FixedReflections(
          const DailyReflection(
            id: 'reflection-2026-11-30',
            title: 'Meditar o Evangelho',
            anchorReference: 'Mt 1',
            anchorExcerpt: 'Dois.',
            body: 'A meditação acompanha o Evangelho do dia.',
            supportingQuote: 'Três.',
            supportingReference: 'Mt 2',
            meditationQuestion: 'O que esse texto pede hoje?',
            closingPrayer: 'Senhor, ajudai-nos a escutar.',
            editorialStatus: 'A partir do Evangelho do dia',
          ),
        ),
      ).fetchDay(date))!;

      expect(day.isReflectionDemo, isFalse);
      expect(day.reflectionNotice, isEmpty);
      expect(day.reflection.title, 'Meditar o Evangelho');
      expect(day.reflection.anchorReference, 'Mt 1');
    },
  );

  test('sem reflexão da IA, o roteiro usa o Evangelho do dia', () async {
    final payload = _payload();
    (payload['leituras'] as Map)['evangelho'] = [
      {
        'referencia': 'Mt 2, 13-18',
        'texto':
            '13Depois que os magos partiram, o Anjo apareceu a José. '
            '14José levantou-se de noite e partiu para o Egito.',
      },
    ];

    final day = (await repository((_) async => _json(payload)).fetchDay(date))!;
    final reflection = day.reflection;

    expect(reflection.anchorReference, 'Mt 2, 13-18');
    expect(
      reflection.anchorExcerpt,
      'Depois que os magos partiram, o Anjo apareceu a José.',
    );
    expect(
      reflection.supportingQuote,
      'José levantou-se de noite e partiu para o Egito.',
    );
    expect(reflection.supportingReference, 'Mt 2, 13-18');
    expect(reflection.body, contains('Mt 2, 13-18'));
    expect(reflection.fullText, isNot(contains('SDD')));
    expect(reflection.editorialStatus, contains('Roteiro'));
  });

  test('divide leituras longas em trechos curtos sem perder texto', () async {
    final long = List.filled(60, 'Uma frase de teste bem comum.').join(' ');
    final payload = _payload();
    (payload['leituras'] as Map)['primeiraLeitura'] = [
      {'texto': long},
    ];

    final day = (await repository((_) async => _json(payload)).fetchDay(date))!;
    final paragraphs = day.readings.first.paragraphs;

    expect(paragraphs.length, greaterThan(1));
    expect(paragraphs.every((p) => p.length <= 700), isTrue);
    expect(paragraphs.join(' '), long);
  });

  test('guarda o resultado em memória e repete depois de uma falha', () async {
    var calls = 0;
    final remote = repository((_) async {
      calls++;
      return calls == 1 ? http.Response('erro', 500) : _json(_payload());
    });

    await expectLater(remote.fetchDay(date), throwsA(isA<Exception>()));
    expect(await remote.fetchDay(date), isNotNull);
    expect(await remote.fetchDay(date), isNotNull);
    expect(calls, 2);
  });

  test(
    'leituras ficam disponíveis enquanto a reflexão está pendente',
    () async {
      final pending = Completer<DailyReflection?>();
      final reflections = _ControlledReflections((_) => pending.future);
      var calls = 0;
      final remote = RemoteLiturgyRepository(
        LocalDemoDataSource(),
        client: MockClient((_) async {
          calls++;
          return _json(_payload());
        }),
        reflections: reflections,
      );
      final complete = remote.fetchDay(date);
      var finished = false;
      unawaited(complete.then((_) => finished = true));
      final readings = (await remote.fetchReadings(date))!;
      expect(readings.readings, hasLength(5));
      expect(readings.reflection.anchorReference, 'Mt 1');
      expect(finished, isFalse);

      // Outra hora do mesmo dia compartilha a requisição de reflexão.
      final another = remote.fetchDay(DateTime(2026, 11, 30, 22));
      await Future<void>.delayed(Duration.zero);
      expect(reflections.calls, 1);
      pending.complete(_reflection('Meditação pronta'));
      final days = await Future.wait([complete, another]);
      for (final day in days) {
        expect(day!.reflection.title, 'Meditação pronta');
        expect(day.isReflectionDemo, isFalse);
        expect(day.reflectionNotice, isEmpty);
        expect(day.readings, same(readings.readings));
        expect(day.isoDate, readings.isoDate);
        expect(day.saint, same(readings.saint));
        expect(day.sourceNotice, readings.sourceNotice);
      }
      await remote.fetchDay(date);
      expect(calls, 1);
      expect(reflections.calls, 1);
    },
  );

  for (final throwsError in [false, true]) {
    test(
      'reflexão ${throwsError ? 'com erro' : 'ausente'} preserva leituras e permite nova tentativa',
      () async {
        final reflections = _ControlledReflections((_) async {
          if (throwsError) throw StateError('offline');
          return null;
        });
        final remote = RemoteLiturgyRepository(
          LocalDemoDataSource(),
          client: MockClient((_) async => _json(_payload())),
          reflections: reflections,
        );
        for (var i = 0; i < 2; i++) {
          final day = (await remote.fetchDay(date))!;
          expect(day.readings, hasLength(5));
          expect(day.reflection.anchorReference, 'Mt 1');
          expect(day.reflection.editorialStatus, contains('Roteiro'));
        }
        expect(reflections.calls, 2);
      },
    );
  }

  test('não consulta reflexão quando a data não tem leituras', () async {
    final reflections = _ControlledReflections(
      (_) async => _reflection('Não usar'),
    );
    final remote = RemoteLiturgyRepository(
      LocalDemoDataSource(),
      client: MockClient((_) async => _json({}, 404)),
      reflections: reflections,
    );
    expect(await remote.fetchDay(date), isNull);
    expect(reflections.calls, 0);
  });

  testWidgets(
    'Hoje mostra leituras antes da reflexão e abre a meditação recebida',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final pending = Completer<DailyReflection?>();
      final remote = RemoteLiturgyRepository(
        LocalDemoDataSource(),
        client: MockClient((_) async => _json(_payload())),
        reflections: _ControlledReflections((_) => pending.future),
      );
      final settings = AppSettingsController();
      final audio = DeviceTtsAudioService(engine: FakeTtsEngine());
      addTearDown(settings.dispose);
      addTearDown(audio.dispose);
      await tester.pumpWidget(_today(remote, date, settings, audio));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('today_reading_api-primeiraLeitura-0')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('today_reflection_loading')), findsOneWidget);

      pending.complete(_reflection('Meditação recebida'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('today_reflection_loading')), findsNothing);
      final card = find.byKey(const Key('today_reflection_card'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      final detail = tester.widget<ReflectionDetailScreen>(
        find.byType(ReflectionDetailScreen),
      );
      expect(detail.reflection.title, 'Meditação recebida');
      expect(detail.isDemo, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'falha na reflexão mantém a tela Hoje com o roteiro do Evangelho',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final pending = Completer<DailyReflection?>();
      final remote = RemoteLiturgyRepository(
        LocalDemoDataSource(),
        client: MockClient((_) async => _json(_payload())),
        reflections: _ControlledReflections((_) => pending.future),
      );
      final settings = AppSettingsController();
      final audio = DeviceTtsAudioService(engine: FakeTtsEngine());
      addTearDown(settings.dispose);
      addTearDown(audio.dispose);
      await tester.pumpWidget(_today(remote, date, settings, audio));
      await tester.pumpAndSettle();
      pending.completeError(StateError('offline'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('today_reading_api-primeiraLeitura-0')),
        findsOneWidget,
      );
      final card = find.byKey(const Key('today_reflection_card'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      final detail = tester.widget<ReflectionDetailScreen>(
        find.byType(ReflectionDetailScreen),
      );
      expect(detail.isDemo, isFalse);
      expect(detail.reflection.anchorReference, 'Mt 1');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('uma reflexão atrasada não substitui a reflexão da nova data', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final oldDate = DateTime(2026, 11, 29);
    final currentDate = DateTime(2026, 11, 30);
    final oldReflection = Completer<DailyReflection?>();
    final currentReflection = Completer<DailyReflection?>();
    final remote = RemoteLiturgyRepository(
      LocalDemoDataSource(),
      client: MockClient(
        (request) async => _json(
          _payload(date: '${request.url.queryParameters['dia']}/11/2026'),
        ),
      ),
      reflections: _ControlledReflections(
        (date) =>
            date == oldDate ? oldReflection.future : currentReflection.future,
      ),
    );
    final settings = AppSettingsController();
    final audio = DeviceTtsAudioService(engine: FakeTtsEngine());
    addTearDown(settings.dispose);
    addTearDown(audio.dispose);
    await tester.pumpWidget(_today(remote, oldDate, settings, audio));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_today(remote, currentDate, settings, audio));
    await tester.pumpAndSettle();
    currentReflection.complete(_reflection('Reflexão atual'));
    await tester.pumpAndSettle();
    oldReflection.complete(_reflection('Reflexão antiga'));
    await tester.pumpAndSettle();
    expect(find.text('Reflexão atual'), findsOneWidget);
    expect(find.text('Reflexão antiga'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('data sem liturgia retorna vazio', () async {
    final remote = repository((_) async => _json({'erro': 'x'}, 404));

    expect(await remote.fetchDay(date), isNull);
  });

  test('recusa a liturgia de outra data', () async {
    final remote = repository((_) async => _json(_payload(date: '29/11/2026')));

    await expectLater(remote.fetchDay(date), throwsFormatException);
  });

  test('a busca na Bíblia funciona mesmo sem internet', () async {
    final source = LocalDemoDataSource();
    final search = LocalSearchRepository(
      bibleRepository: LocalBibleRepository(source),
      liturgyRepository: repository(
        (_) async => throw http.ClientException('offline'),
      ),
      libraryRepository: LocalLibraryRepository(source),
    );

    final results = await search.search('Jo 3,16');

    expect(results.map((r) => r.kind), contains(SearchResultKind.bibleVerse));
  });

  test('a leitura em voz alta ignora números de versículo', () {
    expect(
      spokenText('17Como assim? 9aChegados lá.'),
      'Como assim? Chegados lá.',
    );
    expect(
      spokenText('Fim. 2, 1E assim. 33aquele que'),
      'Fim. E assim. aquele que',
    );
    expect(spokenText('termos:17a “Filho'), 'termos:“Filho');
    expect(spokenText('Eram 144 mil em 40 dias.'), 'Eram 144 mil em 40 dias.');
  });

  testWidgets('sem conexão, a tela Hoje oferece a liturgia oficial', (
    tester,
  ) async {
    final source = LocalDemoDataSource();
    final base = AppDependencies.localDemo(
      audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
    );
    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies(
          liturgyRepository: RemoteLiturgyRepository(
            source,
            client: MockClient(
              (_) async => throw http.ClientException('offline'),
            ),
          ),
          bibleRepository: base.bibleRepository,
          libraryRepository: base.libraryRepository,
          searchRepository: base.searchRepository,
          audioService: base.audioService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar novamente'), findsOneWidget);
    expect(
      find.byKey(const Key('today_official_liturgy_button')),
      findsOneWidget,
    );
  });
}
