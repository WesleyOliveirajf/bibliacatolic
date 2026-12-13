import 'dart:convert';

import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/audio/spoken_text.dart';
import 'package:estudo_biblico/data/models/search_models.dart';
import 'package:estudo_biblico/data/models/liturgy_models.dart';
import 'package:estudo_biblico/data/sources/gospel_reflection_source.dart';
import 'package:estudo_biblico/data/sources/local_demo_data_source.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/data/sources/remote_liturgy_repository.dart';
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
    expect(day.isReflectionDemo, isTrue);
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
