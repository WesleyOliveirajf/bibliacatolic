import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_demo_data_source.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

class _LayoutDataSource extends LocalDemoDataSource {
  @override
  Future<Map<String, dynamic>> loadTodayJson() async => const {};

  @override
  Future<Map<String, dynamic>> loadBibleJson() async => const {};

  @override
  Future<Map<String, dynamic>> loadLibraryJson() async => const {};
}

void main() {
  testWidgets('Site organiza a liturgia conforme a largura do navegador', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies.localDemo(
          dataSource: _LayoutDataSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final celebration = find.byKey(const Key('today_section_celebration'));
    final official = find.byKey(const Key('today_official_liturgy_button'));
    final navigation = find.text('Bíblia');
    final pageTitle = find.text('Liturgia de hoje');

    expect(
      tester.getTopLeft(navigation).dy,
      lessThan(tester.getTopLeft(pageTitle).dy),
    );
    expect(
      tester.getTopLeft(official).dx,
      greaterThan(tester.getTopRight(celebration).dx),
    );

    await tester.binding.setSurfaceSize(const Size(393, 852));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(navigation).dy,
      lessThan(tester.getTopLeft(pageTitle).dy),
    );
    expect(
      tester.getTopLeft(official).dy,
      greaterThan(tester.getBottomLeft(celebration).dy),
    );
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Percurso principal 1: Hoje -> leitura -> Ouvir, Pausar, Retomar e Parar',
    (tester) async {
      final engine = FakeTtsEngine();
      final audio = DeviceTtsAudioService(engine: engine);
      await tester.pumpWidget(
        EstudoBiblicoApp(
          dependencies: AppDependencies.localDemo(audioService: audio),
        ),
      );
      await tester.pumpAndSettle();

      // Verifica ordem Celebração -> aviso de demonstração -> Leituras -> Reflexão.
      final celebrationFinder = find.byKey(
        const Key('today_section_celebration'),
      );
      final demoBannerFinder = find.text('Dia de demonstração');
      final readingsFinder = find.byKey(const Key('today_section_readings'));
      final reflectionFinder = find.byKey(
        const Key('today_section_reflection'),
      );
      final scrollable = find.byType(Scrollable).first;
      final position = tester.state<ScrollableState>(scrollable).position;
      double contentY(Finder finder) =>
          tester.getTopLeft(finder).dy + position.pixels;

      expect(celebrationFinder, findsOneWidget);
      final celebrationY = contentY(celebrationFinder);

      // Identifica claramente o dia como demonstração.
      await tester.scrollUntilVisible(
        demoBannerFinder,
        150,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(demoBannerFinder, findsOneWidget);
      final demoBannerY = contentY(demoBannerFinder);
      expect(celebrationY, lessThan(demoBannerY));

      await tester.scrollUntilVisible(
        readingsFinder,
        80,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(readingsFinder, findsOneWidget);
      final readingsY = contentY(readingsFinder);
      expect(demoBannerY, lessThan(readingsY));

      await tester.scrollUntilVisible(
        reflectionFinder,
        120,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(reflectionFinder, findsOneWidget);
      expect(readingsY, lessThan(contentY(reflectionFinder)));

      // Volta para a primeira leitura e abre o detalhe.
      final firstReadingFinder = find.byKey(
        const Key('today_reading_reading-first'),
      );
      await tester.scrollUntilVisible(
        firstReadingFinder,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(firstReadingFinder);
      await tester.pumpAndSettle();
      await tester.tap(firstReadingFinder);
      await tester.pumpAndSettle();

      final listenButton = find.byKey(const Key('audio_listen_button'));
      await tester.scrollUntilVisible(
        listenButton,
        150,
        scrollable: find.byType(Scrollable).first,
      );

      // Ouvir: o TTS recebe o primeiro parágrafo e o controle passa a Pausar.
      await tester.ensureVisible(listenButton);
      await tester.pumpAndSettle();
      await tester.tap(listenButton);
      await tester.pumpAndSettle();
      expect(engine.spokenTexts, isNotEmpty);
      expect(find.textContaining('Lendo trecho 1 de'), findsOneWidget);
      expect(find.byKey(const Key('audio_pause_button')), findsOneWidget);

      // Pausar: interrompe o trecho e oferece Retomar.
      await tester.tap(find.byKey(const Key('audio_pause_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pausado no trecho 1 de'), findsOneWidget);
      expect(find.byKey(const Key('audio_resume_button')), findsOneWidget);

      // Retomar: volta a ler do início do trecho pausado.
      await tester.tap(find.byKey(const Key('audio_resume_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Lendo trecho 1 de'), findsOneWidget);

      // Parar: encerra a leitura e volta ao botão Ouvir.
      await tester.tap(find.byKey(const Key('audio_stop_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio_listen_button')), findsOneWidget);
    },
  );

  testWidgets('Hoje -> reflexão diária -> Ouvir e Próximo trecho', (
    tester,
  ) async {
    final engine = FakeTtsEngine();
    final audio = DeviceTtsAudioService(engine: engine);
    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies.localDemo(audioService: audio),
      ),
    );
    await tester.pumpAndSettle();

    final readReflectionAction = find.text('Ler reflexão');
    await tester.scrollUntilVisible(
      readReflectionAction,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(readReflectionAction);
    await tester.pumpAndSettle();
    await tester.tap(readReflectionAction);
    await tester.pumpAndSettle();

    expect(find.text('Reflexão de demonstração'), findsOneWidget);

    final listenButton = find.byKey(const Key('audio_listen_button'));
    await tester.scrollUntilVisible(
      listenButton,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(listenButton, findsOneWidget);

    await tester.ensureVisible(listenButton);
    await tester.pumpAndSettle();
    await tester.tap(listenButton);
    await tester.pumpAndSettle();
    expect(find.textContaining('Lendo trecho 1 de'), findsOneWidget);

    // O TTS termina o trecho âncora e avança sozinho para a reflexão.
    engine.completeCurrentUtterance();
    await tester.pumpAndSettle();
    expect(find.textContaining('Lendo trecho 2 de'), findsOneWidget);

    final reflectionBodyHeading = find.text('2. Reflexão');
    await tester.scrollUntilVisible(
      reflectionBodyHeading,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(reflectionBodyHeading, findsOneWidget);
  });

  testWidgets('Hoje -> leitura -> voz indisponível informa sem simular play', (
    tester,
  ) async {
    final engine = FakeTtsEngine(availableLanguages: const {});
    final audio = DeviceTtsAudioService(engine: engine);
    await tester.pumpWidget(
      EstudoBiblicoApp(
        dependencies: AppDependencies.localDemo(audioService: audio),
      ),
    );
    await tester.pumpAndSettle();

    final firstReadingFinder = find.byKey(
      const Key('today_reading_reading-first'),
    );
    await tester.scrollUntilVisible(
      firstReadingFinder,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(firstReadingFinder);
    await tester.pumpAndSettle();
    await tester.tap(firstReadingFinder);
    await tester.pumpAndSettle();

    final listenButton = find.byKey(const Key('audio_listen_button'));
    await tester.scrollUntilVisible(
      listenButton,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(listenButton);
    await tester.pumpAndSettle();
    await tester.tap(listenButton);
    await tester.pumpAndSettle();

    expect(find.text('Voz indisponível neste dispositivo'), findsOneWidget);
    expect(engine.spokenTexts, isEmpty);
    expect(find.byKey(const Key('audio_pause_button')), findsNothing);
  });
}
