import 'dart:typed_data';

import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/data/audio/ambient_audio_service.dart';
import 'package:estudo_biblico/data/audio/ambient_sound_synthesizer.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

class FakeAmbientAudioPlayer implements AmbientAudioPlayer {
  AmbientSound? activeSound;
  double? lastVolume;
  int playCalls = 0;
  int stopCalls = 0;
  int setVolumeCalls = 0;
  bool disposed = false;
  bool failOnPlay = false;

  @override
  Future<void> playLoop(AmbientSound sound, {required double volume}) async {
    playCalls++;
    if (failOnPlay) {
      throw StateError('Falha simulada de áudio');
    }
    activeSound = sound;
    lastVolume = volume;
  }

  @override
  Future<void> setVolume(double volume) async {
    setVolumeCalls++;
    lastVolume = volume;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    activeSound = null;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  group('AmbientSoundSynthesizer', () {
    test('gera WAV PCM 16-bit mono válido para chuva, fogueira e meditação', () {
      const expectedBytes =
          44 +
          AmbientSoundSynthesizer.sampleRate *
              AmbientSoundSynthesizer.durationSeconds *
              2;

      for (final sound in [
        AmbientSound.rain,
        AmbientSound.fireplace,
        AmbientSound.meditation,
      ]) {
        final wav = AmbientSoundSynthesizer.wavFor(sound);
        expect(wav.length, expectedBytes);
        // RIFF .... WAVE
        expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
        expect(String.fromCharCodes(wav.sublist(12, 16)), 'fmt ');
        expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');

        // Confirma que há sinal audível (não é silêncio).
        final data = ByteData.sublistView(wav, 44);
        var maxSample = 0;
        for (var i = 0; i < 4000; i++) {
          final s = data.getInt16(i * 2, Endian.little).abs();
          if (s > maxSample) maxSample = s;
        }
        expect(maxSample, greaterThan(500));

        // Cache retorna exatamente a mesma instância.
        expect(identical(wav, AmbientSoundSynthesizer.wavFor(sound)), isTrue);
      }
    });
  });

  group('AmbientAudioController', () {
    test('inicia desligado com volume padrão bem baixo (18%)', () {
      final player = FakeAmbientAudioPlayer();
      final controller = AmbientAudioController(player: player);
      addTearDown(controller.dispose);

      expect(controller.sound, AmbientSound.off);
      expect(controller.isPlaying, isFalse);
      expect(controller.volume, AmbientAudioController.defaultVolume);
      expect(controller.volumePercent, 18);
      expect(player.playCalls, 0);
    });

    test('alterna sons e aplica volume ao reprodutor', () async {
      final player = FakeAmbientAudioPlayer();
      final controller = AmbientAudioController(player: player);
      addTearDown(controller.dispose);

      await controller.selectSound(AmbientSound.rain);
      expect(controller.sound, AmbientSound.rain);
      expect(controller.isPlaying, isTrue);
      expect(player.activeSound, AmbientSound.rain);
      expect(player.lastVolume, closeTo(0.18, 0.001));

      await controller.setVolume(0.35);
      expect(controller.volumePercent, 35);
      expect(player.lastVolume, closeTo(0.35, 0.001));
      expect(player.setVolumeCalls, 1);

      await controller.selectSound(AmbientSound.fireplace);
      expect(controller.sound, AmbientSound.fireplace);
      expect(player.activeSound, AmbientSound.fireplace);
      expect(player.lastVolume, closeTo(0.35, 0.001));

      await controller.selectSound(AmbientSound.meditation);
      expect(controller.sound, AmbientSound.meditation);
      expect(player.activeSound, AmbientSound.meditation);

      await controller.stop();
      expect(controller.sound, AmbientSound.off);
      expect(controller.isPlaying, isFalse);
      expect(player.activeSound, isNull);
    });

    test('volta para desligado e expõe erro se o player falhar', () async {
      final player = FakeAmbientAudioPlayer()..failOnPlay = true;
      final controller = AmbientAudioController(player: player);
      addTearDown(controller.dispose);

      await controller.selectSound(AmbientSound.rain);
      expect(controller.sound, AmbientSound.off);
      expect(controller.errorMessage, isNotNull);
    });

    test('setDucked atenua volume efetivo no player sem alterar volumePercent', () async {
      final player = FakeAmbientAudioPlayer();
      final controller = AmbientAudioController(
        player: player,
        initialVolume: 0.40,
      );
      addTearDown(controller.dispose);

      await controller.selectSound(AmbientSound.rain);
      expect(player.lastVolume, closeTo(0.40, 0.001));

      await controller.setDucked(true);
      expect(controller.isDucked, isTrue);
      expect(controller.volumePercent, 40);
      expect(
        player.lastVolume,
        closeTo(0.40 * AmbientAudioController.duckFactor, 0.001),
      );

      await controller.setDucked(false);
      expect(controller.isDucked, isFalse);
      expect(player.lastVolume, closeTo(0.40, 0.001));
    });
  });

  group('UI de som ambiente no site', () {
    testWidgets(
      'permite escolher chuva, fogueira, meditação e ajustar volume pelo topo',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final player = FakeAmbientAudioPlayer();
        final ambient = AmbientAudioController(player: player);
        addTearDown(ambient.dispose);

        await tester.pumpWidget(
          EstudoBiblicoApp(
            dependencies: AppDependencies.localDemo(),
            ambientAudioController: ambient,
          ),
        );
        await tester.pumpAndSettle();

        final headerBtn = find.byKey(const Key('top_ambient_sound_button'));
        expect(headerBtn, findsOneWidget);
        expect(find.descendant(of: headerBtn, matching: find.text('Som')), findsOneWidget);

        // Abre o painel de som ambiente.
        await tester.tap(headerBtn);
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Som ambiente'),
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('ambient_sound_rain')), findsOneWidget);
        expect(find.byKey(const Key('ambient_sound_fireplace')), findsOneWidget);
        expect(find.byKey(const Key('ambient_sound_meditation')), findsOneWidget);
        expect(find.byKey(const Key('ambient_volume_label')), findsOneWidget);
        expect(find.text('18% • suave'), findsOneWidget);

        // Escolhe Chuva.
        await tester.tap(find.byKey(const Key('ambient_sound_rain')));
        await tester.pumpAndSettle();
        expect(ambient.sound, AmbientSound.rain);
        expect(player.activeSound, AmbientSound.rain);

        // Escolhe Fogueira.
        await tester.tap(find.byKey(const Key('ambient_sound_fireplace')));
        await tester.pumpAndSettle();
        expect(ambient.sound, AmbientSound.fireplace);

        // Escolhe Meditação.
        await tester.tap(find.byKey(const Key('ambient_sound_meditation')));
        await tester.pumpAndSettle();
        expect(ambient.sound, AmbientSound.meditation);

        // Ajusta volume pelo slider.
        final sliderFinder = find.byKey(const Key('ambient_volume_slider'));
        final slider = tester.widget<Slider>(sliderFinder);
        slider.onChanged?.call(0.45);
        await tester.pumpAndSettle();
        expect(ambient.volumePercent, 45);
        expect(find.text('45%'), findsOneWidget);

        // Fecha o diálogo e confere que o botão do topo mostra "Meditação".
        await tester.tap(find.byTooltip('Fechar'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: headerBtn, matching: find.text('Meditação')),
          findsOneWidget,
        );

        // Abre Ajustes e confere o card de Som ambiente sincronizado.
        await tester.tap(find.byKey(const Key('top_settings_button')));
        await tester.pumpAndSettle();
        final settingsCard = find.byKey(
          const Key('settings_ambient_sound_card'),
        );
        await tester.scrollUntilVisible(
          settingsCard,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(settingsCard, findsOneWidget);

        // Desliga pelos Ajustes.
        await tester.tap(find.byKey(const Key('ambient_sound_off')));
        await tester.pumpAndSettle();
        expect(ambient.sound, AmbientSound.off);
        expect(player.activeSound, isNull);
      },
    );

    testWidgets(
      'controle flutuante aparece no Santo Terço e permite ligar e desligar som',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final player = FakeAmbientAudioPlayer();
        final ambient = AmbientAudioController(player: player);
        addTearDown(ambient.dispose);

        await tester.pumpWidget(
          EstudoBiblicoApp(
            dependencies: AppDependencies.localDemo(),
            ambientAudioController: ambient,
          ),
        );
        await tester.pumpAndSettle();

        // Entra na página interna do Santo Terço.
        await tester.tap(find.byKey(const Key('today_rosary_button')));
        await tester.pumpAndSettle();
        expect(find.text('Santo Terço'), findsOneWidget);

        // O botão flutuante está disponível dentro do Terço.
        final floatingTrigger = find.byKey(
          const Key('floating_ambient_sound_trigger'),
        );
        expect(floatingTrigger, findsOneWidget);

        await tester.tap(floatingTrigger);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('ambient_sound_rain')));
        await tester.pumpAndSettle();
        expect(ambient.sound, AmbientSound.rain);

        await tester.tap(find.byTooltip('Fechar'));
        await tester.pumpAndSettle();

        expect(find.text('Chuva • 18%'), findsOneWidget);

        // Desliga em 1 clique pelo botão rápido no flutuante.
        await tester.tap(find.byKey(const Key('floating_ambient_sound_stop')));
        await tester.pumpAndSettle();
        expect(ambient.sound, AmbientSound.off);
      },
    );

    testWidgets(
      'mini-player global controla leitura em Orações e atenua som ambiente automaticamente',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final ambientPlayer = FakeAmbientAudioPlayer();
        final ambient = AmbientAudioController(
          player: ambientPlayer,
          initialVolume: 0.40,
        );
        addTearDown(ambient.dispose);

        final ttsEngine = FakeTtsEngine();
        final audioService = DeviceTtsAudioService(engine: ttsEngine);

        await ambient.selectSound(AmbientSound.rain);

        await tester.pumpWidget(
          EstudoBiblicoApp(
            dependencies: AppDependencies.localDemo(audioService: audioService),
            ambientAudioController: ambient,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('global_audio_mini_player')), findsNothing);

        // Abre Orações -> Pai-Nosso e inicia leitura em voz alta.
        await tester.tap(find.text('Orações'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('prayer_pai-nosso')));
        await tester.pumpAndSettle();

        final listenButton = find.byKey(const Key('audio_listen_button'));
        expect(listenButton, findsOneWidget);
        await tester.tap(listenButton);
        await tester.pumpAndSettle();

        expect(ttsEngine.spokenTexts.single, contains('Pai nosso'));
        expect(ambient.isDucked, isTrue);
        expect(
          ambientPlayer.lastVolume,
          closeTo(0.40 * AmbientAudioController.duckFactor, 0.001),
        );

        // Volta para a lista de orações; o mini-player global segue visível.
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('global_audio_mini_player')),
          findsOneWidget,
        );

        // Pausa pelo mini-player -> som ambiente volta ao volume normal.
        await tester.tap(find.byKey(const Key('mini_audio_pause_button')));
        await tester.pumpAndSettle();
        expect(ambient.isDucked, isFalse);
        expect(ambientPlayer.lastVolume, closeTo(0.40, 0.001));

        // Para pelo mini-player -> mini-player desaparece.
        await tester.tap(find.byKey(const Key('mini_audio_stop_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('global_audio_mini_player')), findsNothing);
      },
    );
  });
}
