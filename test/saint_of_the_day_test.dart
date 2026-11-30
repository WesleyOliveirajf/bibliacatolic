import 'dart:convert';

import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/app/app_settings.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_demo_data_source.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/data/sources/remote_liturgy_repository.dart';
import 'package:estudo_biblico/data/sources/saint_catalog.dart';
import 'package:estudo_biblico/features/today/saint_detail_screen.dart';
import 'package:estudo_biblico/features/today/today_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

void main() {
  test('SaintCatalog resolve datas específicas, título da API e fallback', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final andrew = SaintCatalog.forDate(DateTime(2026, 11, 30));
    expect(andrew.name, 'Santo André, Apóstolo');
    expect(andrew.imageAsset, 'assets/santos/santo-andre-apostolo.jpg');
    expect(andrew.historyParagraphs, isNotEmpty);
    expect(andrew.prayer, isNotEmpty);

    final xavier = SaintCatalog.forDate(DateTime(2026, 12, 3));
    expect(xavier.name, 'São Francisco Xavier');
    expect(xavier.imageAsset, 'assets/santos/sao-francisco-xavier.jpg');

    final dynamicSaint = SaintCatalog.forDate(
      DateTime(2026, 4, 10),
      celebrationTitle: 'São Miguel dos Santos, Memória',
      collectPrayer: 'Oração coleta de teste. Amém.',
    );
    expect(dynamicSaint.name, 'São Miguel dos Santos');
    expect(dynamicSaint.prayer, 'Oração coleta de teste. Amém.');

    final fallback = SaintCatalog.forDate(DateTime(2026, 4, 10));
    expect(fallback.name, 'Todos os Santos e Santas de Deus');
    expect(fallback.historyParagraphs, isNotEmpty);
    expect(fallback.prayer, isNotEmpty);

    // Garante que todas as imagens mapeadas para o ano inteiro existem nos assets.
    final checkedAssets = <String>{};
    for (
      var date = DateTime.utc(2028, 1, 1);
      date.isBefore(DateTime.utc(2029, 1, 1));
      date = date.add(const Duration(days: 1))
    ) {
      final asset = SaintCatalog.forDate(date).imageAsset;
      if (checkedAssets.add(asset)) {
        expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
      }
    }
  });

  test('RemoteLiturgyRepository associa o santo do dia à celebração', () async {
    final repo = RemoteLiturgyRepository(
      LocalDemoDataSource(),
      client: MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'data': '30/11/2026',
              'liturgia': 'Santo André, Apóstolo, Festa',
              'cor': 'Vermelho',
              'oracoes': {'coleta': 'Oração da coleta.'},
              'leituras': {
                'primeiraLeitura': [
                  {'referencia': 'Rm 10', 'titulo': 'Leitura', 'texto': 'Um.'},
                ],
                'salmo': <Object>[],
                'segundaLeitura': <Object>[],
                'evangelho': <Object>[],
                'extras': <Object>[],
              },
            }),
          ),
          200,
        ),
      ),
    );

    final day = (await repo.fetchDay(DateTime(2026, 11, 30)))!;
    expect(day.saintOfTheDay, 'Santo André, Apóstolo');
    expect(day.saint?.name, 'Santo André, Apóstolo');
  });

  testWidgets(
    'Card do santo fica abaixo da liturgia do dia e abre história e oração',
    (tester) async {
      final engine = FakeTtsEngine();
      final audio = DeviceTtsAudioService(engine: engine);
      final settings = AppSettingsController();
      final dependencies = AppDependencies.localDemo(audioService: audio);

      Future<void> checkBelowOfficial(Size size) async {
        await tester.binding.setSurfaceSize(size);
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

        final rosaryButton = find.byKey(const Key('today_rosary_button'));
        final saintCard = find.byKey(const Key('today_saint_card'));
        final scrollable = find.byType(Scrollable).first;
        final position = tester.state<ScrollableState>(scrollable).position;
        double contentY(Finder finder, Offset Function(Finder) point) =>
            point(finder).dy + position.pixels;

        await tester.scrollUntilVisible(
          rosaryButton,
          120,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();
        expect(rosaryButton, findsOneWidget);
        final rosaryBottomY = contentY(rosaryButton, tester.getBottomLeft);

        await tester.scrollUntilVisible(
          saintCard,
          120,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();
        expect(saintCard, findsOneWidget);
        final saintTopY = contentY(saintCard, tester.getTopLeft);
        expect(saintTopY, greaterThan(rosaryBottomY));
      }

      addTearDown(() => tester.binding.setSurfaceSize(null));

      await checkBelowOfficial(const Size(1280, 900));
      await checkBelowOfficial(const Size(393, 852));

      final saintCard = find.byKey(const Key('today_saint_card'));
      await tester.scrollUntilVisible(
        saintCard,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(saintCard);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('today_saint_image')), findsOneWidget);
      await tester.tap(saintCard);
      await tester.pumpAndSettle();

      expect(find.byType(SaintDetailScreen), findsOneWidget);
      expect(find.byKey(const Key('saint_detail_image')), findsOneWidget);
      expect(find.text('Santo André, Apóstolo'), findsOneWidget);

      final historyCard = find.byKey(const Key('saint_detail_history_card'));
      await tester.scrollUntilVisible(
        historyCard,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(historyCard, findsOneWidget);
      expect(find.text('Resumo da história'), findsOneWidget);
      expect(find.textContaining('Patras'), findsOneWidget);

      final prayerCard = find.byKey(const Key('saint_detail_prayer_card'));
      await tester.scrollUntilVisible(
        prayerCard,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(prayerCard, findsOneWidget);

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

      final footer = find.text('Criado por Wesley Oliveira');
      await tester.scrollUntilVisible(
        footer,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(footer, findsOneWidget);
    },
  );

  testWidgets('Rodapé exibe Criado por Wesley Oliveira nas páginas principais', (
    tester,
  ) async {
    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies.localDemo(
          audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> expectFooterVisible() async {
      final footer = find.text('Criado por Wesley Oliveira');
      await tester.scrollUntilVisible(
        footer,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(footer, findsOneWidget);
    }

    await expectFooterVisible();

    await tester.tap(find.text('Bíblia'));
    await tester.pumpAndSettle();
    await expectFooterVisible();

    await tester.tap(find.text('História'));
    await tester.pumpAndSettle();
    await expectFooterVisible();
  });
}
