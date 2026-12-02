import 'dart:async';
import 'dart:convert';

import 'package:estudo_biblico/data/audio/audio_service.dart';
import 'package:estudo_biblico/data/audio/cloud_tts_engine.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_tts_engine.dart';

class _FakePlayer implements CloudAudioPlayer {
  final _complete = StreamController<void>.broadcast();
  final played = <Uint8List>[];
  int pauses = 0;
  int resumes = 0;
  int stops = 0;
  bool disposed = false;

  @override
  Stream<void> get onComplete => _complete.stream;

  @override
  Future<void> play(Uint8List mp3) async => played.add(mp3);

  @override
  Future<void> pause() async => pauses++;

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<void> stop() async => stops++;

  void finish() => _complete.add(null);

  @override
  void dispose() {
    disposed = true;
    _complete.close();
  }
}

void main() {
  final endpoint = Uri.parse('https://exemplo.test/functions/v1/tts-azure');

  test('envia texto e taxa à função e toca o MP3 devolvido', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response.bytes(
        [1, 2, 3],
        200,
        headers: {'content-type': 'audio/mpeg'},
      );
    });
    final player = _FakePlayer();
    final fallback = FakeTtsEngine();
    final engine = CloudTtsEngine(
      endpoint: endpoint,
      apiKey: 'chave-publica',
      client: client,
      player: player,
      fallback: fallback,
      isWeb: false,
    );

    await engine.setVoice(CloudTtsEngine.neuralVoices[1]);
    await engine.setSpeechRate(0.75); // 1,5x no celular (escala do plugin)
    await engine.speak('No princípio');

    expect(sent.url, endpoint);
    expect(sent.headers['apikey'], 'chave-publica');
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(body['text'], 'No princípio');
    expect(body['voice'], 'pt-BR-AntonioNeural');
    expect(body['ratePercent'], 50);
    expect(player.played.single, [1, 2, 3]);
    expect(fallback.spokenTexts, isEmpty);
  });

  test('quando o servidor falha, lê com a voz do dispositivo', () async {
    final client = MockClient((_) async => http.Response('erro', 503));
    final fallback = FakeTtsEngine();
    final engine = CloudTtsEngine(
      endpoint: endpoint,
      client: client,
      player: _FakePlayer(),
      fallback: fallback,
    );

    await engine.speak('Salmo 23');

    expect(fallback.spokenTexts, ['Salmo 23']);
  });

  test('trechos longos demais vão direto para a voz do dispositivo', () async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      return http.Response.bytes([1], 200);
    });
    final fallback = FakeTtsEngine();
    final engine = CloudTtsEngine(
      endpoint: endpoint,
      client: client,
      player: _FakePlayer(),
      fallback: fallback,
    );
    final longText = 'a' * (CloudTtsEngine.maxCloudChars + 1);

    await engine.speak(longText);

    expect(requests, 0);
    expect(fallback.spokenTexts, [longText]);
  });

  test(
    'a conclusão do áudio na nuvem chama o manipulador da leitura',
    () async {
      final client = MockClient((_) async => http.Response.bytes([9], 200));
      final player = _FakePlayer();
      final engine = CloudTtsEngine(
        endpoint: endpoint,
        client: client,
        player: player,
        fallback: FakeTtsEngine(),
        isWeb: true,
      );
      var completed = 0;
      engine.setCompletionHandler(() => completed++);

      await engine.speak('João 1:1');
      expect(completed, 0);

      player.finish();
      await Future<void>.delayed(Duration.zero);
      expect(completed, 1);

      player.dispose();
    },
  );

  test('vozes fora da lista do servidor são ignoradas', () async {
    final engine = CloudTtsEngine(
      endpoint: endpoint,
      client: MockClient((_) async => http.Response.bytes([1], 200)),
      player: _FakePlayer(),
      fallback: FakeTtsEngine(),
    );
    await engine.setVoice(const TtsVoiceOption(name: 'Eddy', locale: 'pt-BR'));
    expect(
      await engine.getVoices(),
      everyElement(
        predicate<TtsVoiceOption>((voice) => voice.name.endsWith('Neural')),
      ),
    );
    expect(await engine.isLanguageAvailable('pt-BR'), isTrue);
    expect(await engine.isLanguageAvailable('en-US'), isFalse);
  });

  test(
    'circuit breaker evita repetir 503 e seleciona melhor voz natural do dispositivo',
    () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('{"error":"Voz neural não configurada"}', 503);
      });
      const roboticEddy = TtsVoiceOption(
        name: 'Eddy (Português (Brasil))',
        locale: 'pt-BR',
      );
      const naturalLocal = TtsVoiceOption(
        name: 'Microsoft Francisca Online (Natural) - Portuguese (Brazil)',
        locale: 'pt-BR',
        isNatural: true,
      );
      final fallback = FakeTtsEngine(voices: const [roboticEddy, naturalLocal]);
      var now = DateTime(2026, 12, 2, 12, 0);
      final engine = CloudTtsEngine(
        endpoint: endpoint,
        client: client,
        player: _FakePlayer(),
        fallback: fallback,
        clock: () => now,
      );

      var voiceChanges = 0;
      engine.setVoicesChangedHandler(() => voiceChanges++);

      await engine.speak('Primeiro verso');
      expect(requests, 1);
      expect(voiceChanges, 1);
      expect(engine.isUsingCloudVoice, isFalse);
      expect(fallback.lastVoice?.name, naturalLocal.name);
      expect(fallback.spokenTexts, ['Primeiro verso']);

      // Segunda leitura dentro da janela de cooldown vai direto ao fallback.
      await engine.speak('Segundo verso');
      expect(requests, 1);
      expect(fallback.spokenTexts, ['Primeiro verso', 'Segundo verso']);

      // Ao trocar voz manualmente no fallback, ela é aplicada ao motor local.
      await engine.setVoice(roboticEddy);
      expect(fallback.lastVoice?.name, roboticEddy.name);
    },
  );

  test(
    'cache em memória e prefetch evitam novas requisições HTTP e pause/resume preserva o MP3',
    () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final text = body['text'] as String;
        return http.Response.bytes(utf8.encode('mp3:$text'), 200);
      });
      final player = _FakePlayer();
      final engine = CloudTtsEngine(
        endpoint: endpoint,
        client: client,
        player: player,
        fallback: FakeTtsEngine(),
      );
      final service = DeviceTtsAudioService(engine: engine);

      await service.play(
        contentId: 'c1',
        title: 'Leitura',
        segments: const [
          AudioSegment(id: 's1', label: 'Trecho 1', text: 'No princípio.'),
          AudioSegment(id: 's2', label: 'Trecho 2', text: 'Era o Verbo.'),
        ],
      );

      // Prefetch do trecho 2 já deve ter aquecido o cache durante o trecho 1.
      await Future<void>.delayed(Duration.zero);
      expect(requests, 2);
      expect(player.played.length, 1);

      // Pausa e retoma no ponto exato sem nova requisição nem reinício do player.
      await service.pause();
      expect(player.pauses, 1);
      expect(service.state.status, AudioPlaybackStatus.paused);
      expect(service.state.supportsMidSentencePause, isTrue);

      await service.resume();
      expect(player.resumes, 1);
      expect(requests, 2);
      expect(player.played.length, 1);

      // Ao concluir o trecho 1, o trecho 2 toca direto do cache sem HTTP extra.
      player.finish();
      await Future<void>.delayed(Duration.zero);
      expect(requests, 2);
      expect(player.played.length, 2);

      // Repetir o trecho 1 também acerta o cache.
      await service.previousSegment();
      await Future<void>.delayed(Duration.zero);
      expect(requests, 2);
      expect(player.played.length, 3);

      service.dispose();
    },
  );
}
