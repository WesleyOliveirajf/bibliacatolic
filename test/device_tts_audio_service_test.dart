import 'package:estudo_biblico/app/app_settings.dart';
import 'package:estudo_biblico/data/audio/audio_service.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/audio/spoken_text.dart';
import 'package:estudo_biblico/shared/widgets/audio_control_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  test('spokenText expande referências bíblicas, Catecismo, datas e romanos sem quebrar prefixos', () {
    expect(
      spokenText('Passagem: 2Tm 3,16-17 e 2Ts 2,15.'),
      'Passagem: Segunda Timóteo, capítulo 3, versículos 16 a 17 e Segunda Tessalonicenses, capítulo 2, versículo 15.',
    );
    expect(
      spokenText('Confissões, c. 397–400, Livro I e João Paulo II (CIC § 105–130).'),
      'Confissões, por volta de 397 a 400, Livro Primeiro e João Paulo Segundo (Catecismo da Igreja Católica parágrafos 105 a 130).',
    );
    // Garante que "Os 10 mandamentos" não vira "Oséias 10 mandamentos".
    expect(spokenText('Os 10 mandamentos.'), 'Os 10 mandamentos.');
    // Idempotência.
    final once = spokenText('2Tm 3,16-17 • CIC § 105–130 • c. 397–400');
    expect(spokenText(once), once);
  });

  test('splitForNaturalSpeech divide textos longos preservando frases', () {
    final longParagraph = List.filled(
      8,
      'Senhor, fazei-me instrumento de vossa paz e misericórdia.',
    ).join(' ');
    final chunks = splitForNaturalSpeech(longParagraph, maxChunkChars: 140);
    expect(chunks.length, greaterThan(1));
    expect(chunks.every((c) => c.length <= 140), isTrue);
    expect(chunks.join(' '), longParagraph);
  });

  test('prioriza qualidade premium/enhanced no iOS e formata códigos Google Android', () {
    const iosCompact = TtsVoiceOption(
      name: 'Luciana',
      locale: 'pt-BR',
      identifier: 'com.apple.ttsbundle.Luciana-compact',
      quality: 'default',
    );
    const iosPremium = TtsVoiceOption(
      name: 'Luciana',
      locale: 'pt-BR',
      identifier: 'com.apple.voice.premium.pt-BR.Luciana',
      quality: 'premium',
      isNatural: true,
    );
    final ranked = DeviceTtsAudioService.rankVoicesForLanguage(
      const [iosCompact, iosPremium],
      'pt-BR',
    );
    expect(ranked.length, 1);
    expect(ranked.single.identifier, iosPremium.identifier);
    expect(ranked.single.isNatural, isTrue);

    const googleNet = TtsVoiceOption(
      name: 'pt-br-x-pte-network',
      locale: 'pt-BR',
      isNatural: true,
    );
    const googleLocal = TtsVoiceOption(
      name: 'pt-br-x-afs-local',
      locale: 'pt-BR',
      isNatural: false,
    );
    const azureMultilingual = TtsVoiceOption(
      name: 'pt-BR-ThalitaMultilingualNeural',
      locale: 'pt-BR',
      isNatural: true,
      isCloud: true,
    );
    const azureHd = TtsVoiceOption(
      name: 'pt-BR-Thalita:DragonHDLatestNeural',
      locale: 'pt-BR',
      isNatural: true,
      isCloud: true,
    );
    expect(googleNet.displayLabel, 'Voz Brasileira 2 (Natural)');
    expect(googleLocal.displayLabel, 'Voz Brasileira 1 (Local)');
    expect(azureMultilingual.displayLabel, 'Thalita (Natural)');
    expect(azureHd.displayLabel, 'Thalita HD (Natural)');
  });

  test('ignora erros benignos de interrupção e divide trechos longos na Web sem perder o índice', () async {
    final engine = FakeTtsEngine();
    final service = DeviceTtsAudioService(engine: engine, isWeb: true);
    final longText = List.filled(
      10,
      'O Senhor é o meu pastor e nada me faltará em todo o caminho.',
    ).join(' ');

    await service.play(
      contentId: 'long-1',
      title: 'Salmo longo',
      segments: [AudioSegment(id: 's1', label: 'Salmo', text: longText)],
    );

    expect(service.state.status, AudioPlaybackStatus.playing);
    expect(engine.spokenTexts.length, 1);

    // Erro de cancelamento da Web Speech API não deve quebrar a reprodução.
    engine.emitError('interrupted');
    expect(service.state.status, AudioPlaybackStatus.playing);

    // Avança pelos sub-trechos internos mantendo currentSegmentIndex = 0 até concluir.
    while (service.state.status == AudioPlaybackStatus.playing) {
      engine.completeCurrentUtterance();
    }
    expect(engine.spokenTexts.length, greaterThan(1));
    expect(service.state.status, AudioPlaybackStatus.idle);
    expect(service.state.statusHeadline, 'Leitura concluída');

    service.dispose();
  });

  testWidgets('AudioControlCard restaura e salva preferência de voz e velocidade', (
    tester,
  ) async {
    const voiceA = TtsVoiceOption(
      name: 'pt-BR-ThalitaMultilingualNeural',
      locale: 'pt-BR',
      isNatural: true,
    );
    const voiceB = TtsVoiceOption(
      name: 'pt-BR-AntonioNeural',
      locale: 'pt-BR',
      isNatural: true,
    );
    final engine = FakeTtsEngine(voices: const [voiceA, voiceB]);
    final service = DeviceTtsAudioService(engine: engine);
    addTearDown(service.dispose);
    final settings = AppSettingsController(
      initialSpeechRate: 1.25,
      initialPreferredVoiceId: voiceB.id,
    );
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AudioControlCard(
              audioService: service,
              settings: settings,
              contentId: 'test-pref',
              contentTitle: 'Teste',
              segments: sampleSegments,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(service.state.selectedVoice, voiceB);
    expect(service.state.speechRate, 1.25);

    await tester.tap(find.byKey(Key('audio_voice_${voiceA.name}')));
    await tester.pumpAndSettle();
    expect(settings.preferredVoiceId, voiceA.id);

    await tester.tap(find.byKey(const Key('audio_rate_1.5')));
    await tester.pumpAndSettle();
    expect(settings.speechRate, 1.5);
    expect(service.state.speechRate, 1.5);
  });
}
