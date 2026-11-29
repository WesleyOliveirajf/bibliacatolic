import 'package:estudo_biblico/data/audio/audio_service.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/audio/spoken_text.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_tts_engine.dart';

void main() {
  const sampleSegments = [
    AudioSegment(id: 's1', label: 'Parágrafo 1', text: 'Primeiro trecho.'),
    AudioSegment(id: 's2', label: 'Parágrafo 2', text: 'Segundo trecho.'),
    AudioSegment(id: 's3', label: 'Parágrafo 3', text: 'Terceiro trecho.'),
  ];

  test(
    'Reproduz trechos em sequência, pausa preservando trecho, retoma e conclui',
    () async {
      final engine = FakeTtsEngine();
      final service = DeviceTtsAudioService(engine: engine);

      await service.play(
        contentId: 'reading-1',
        title: '1ª Leitura',
        segments: sampleSegments,
      );

      expect(service.state.status, AudioPlaybackStatus.playing);
      expect(service.state.currentSegmentIndex, 0);
      expect(engine.lastLanguage, 'pt-BR');
      expect(engine.spokenTexts, ['Primeiro trecho.']);

      // Conclui trecho 1 -> avança automaticamente para trecho 2.
      engine.completeCurrentUtterance();
      expect(service.state.status, AudioPlaybackStatus.playing);
      expect(service.state.currentSegmentIndex, 1);
      expect(engine.spokenTexts.last, 'Segundo trecho.');

      // Pausa no trecho 2 e retoma do início do trecho 2.
      await service.pause();
      expect(service.state.status, AudioPlaybackStatus.paused);
      expect(service.state.currentSegmentIndex, 1);

      await service.resume();
      expect(service.state.status, AudioPlaybackStatus.playing);
      expect(service.state.currentSegmentIndex, 1);
      expect(engine.spokenTexts.last, 'Segundo trecho.');

      // Avança manualmente para o trecho 3 e conclui.
      await service.nextSegment();
      expect(service.state.currentSegmentIndex, 2);
      expect(engine.spokenTexts.last, 'Terceiro trecho.');

      engine.completeCurrentUtterance();
      expect(service.state.status, AudioPlaybackStatus.idle);
      expect(service.state.statusHeadline, 'Leitura concluída');

      service.dispose();
    },
  );

  test(
    'Reporta voz indisponível quando pt-BR e pt não existem no dispositivo',
    () async {
      final engine = FakeTtsEngine(availableLanguages: const {'en-US'});
      final service = DeviceTtsAudioService(engine: engine);

      await service.play(
        contentId: 'reading-1',
        title: '1ª Leitura',
        segments: sampleSegments,
      );

      expect(service.state.status, AudioPlaybackStatus.voiceUnavailable);
      expect(engine.spokenTexts, isEmpty);

      service.dispose();
    },
  );

  test('Atualiza velocidade de reprodução e reinicia o trecho ativo', () async {
    final engine = FakeTtsEngine();
    final service = DeviceTtsAudioService(engine: engine);

    await service.play(
      contentId: 'reading-1',
      title: '1ª Leitura',
      segments: sampleSegments,
    );
    expect(engine.lastPluginRate, 0.5);

    await service.setSpeechRate(1.5);
    expect(service.state.speechRate, 1.5);
    expect(engine.lastPluginRate, 0.75);
    expect(engine.spokenTexts.length, 2);

    await service.stop();
    expect(service.state.status, AudioPlaybackStatus.idle);

    service.dispose();
  });

  test(
    'Prioriza vozes naturais pt-BR, evita vozes robóticas e aplica taxa 1.0 na Web',
    () async {
      const roboticEddy = TtsVoiceOption(
        name: 'Eddy (Português (Brasil))',
        locale: 'pt-BR',
      );
      const googleBr = TtsVoiceOption(
        name: 'Google português do Brasil',
        locale: 'pt-BR',
      );
      const naturalFrancisca = TtsVoiceOption(
        name: 'Microsoft Francisca Online (Natural) - Portuguese (Brazil)',
        locale: 'pt-BR',
      );
      const englishVoice = TtsVoiceOption(name: 'Samantha', locale: 'en-US');

      final engine = FakeTtsEngine(
        voices: const [roboticEddy, englishVoice, googleBr, naturalFrancisca],
      );
      final service = DeviceTtsAudioService(engine: engine, isWeb: true);

      await service.play(
        contentId: 'reading-1',
        title: '1ª Leitura',
        segments: sampleSegments,
      );

      // Escolhe a voz neural mais natural e oculta Eddy robótica do seletor.
      expect(engine.lastVoice?.name, naturalFrancisca.name);
      expect(service.state.selectedVoice?.name, naturalFrancisca.name);
      expect(service.state.availableVoices.length, 2);
      expect(
        service.state.availableVoices.any((v) => v.name.contains('Eddy')),
        isFalse,
      );
      // Na Web, 1.0x deve enviar taxa 1.0 (e não 0.5 em câmera lenta).
      expect(engine.lastPluginRate, 1.0);

      // Troca manual de voz durante a reprodução reinicia trecho com a nova voz.
      await service.selectVoice(service.state.availableVoices.last);
      expect(engine.lastVoice?.name, googleBr.name);
      expect(engine.spokenTexts.length, 2);

      service.dispose();
    },
  );

  test('spokenText suaviza símbolos litúrgicos e abreviações para leitura', () {
    expect(
      spokenText('Louvai ao Senhor * porque Ele é bom.'),
      'Louvai ao Senhor, porque Ele é bom.',
    );
    expect(
      spokenText('Pelo sinal + da santa cruz'),
      'Pelo sinal da santa cruz',
    );
    expect(
      spokenText('Cf. S. Pedro e N. Sra. — Amém.'),
      'Conforme São Pedro e Nossa Senhora, Amém.',
    );
  });
}
