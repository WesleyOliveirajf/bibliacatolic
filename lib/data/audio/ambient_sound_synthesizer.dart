import 'dart:math' as math;
import 'dart:typed_data';

import 'ambient_audio_service.dart';

/// Sintetiza loops contínuos (seamless) em WAV PCM 16-bit mono para os sons
/// ambiente (chuva, fogueira e meditação), sem exigir download externo nem
/// arquivos pesados no pacote do site.
class AmbientSoundSynthesizer {
  const AmbientSoundSynthesizer._();

  static const int sampleRate = 22050;
  static const int durationSeconds = 10;
  static const int overlapSeconds = 2;
  static const int _nSamples = sampleRate * durationSeconds;
  static const int _nOverlap = sampleRate * overlapSeconds;
  static const int _nTotal = _nSamples + _nOverlap;

  static final Map<AmbientSound, Uint8List> _cache = {};

  /// Retorna os bytes WAV do som solicitado, usando cache em memória.
  static Uint8List wavFor(AmbientSound sound) {
    assert(sound != AmbientSound.off);
    return _cache.putIfAbsent(sound, () => _buildWav(sound));
  }

  static Uint8List _buildWav(AmbientSound sound) {
    final samples = switch (sound) {
      AmbientSound.rain => _generateRain(),
      AmbientSound.fireplace => _generateFireplace(),
      AmbientSound.meditation => _generateMeditation(),
      AmbientSound.off => Float64List(0),
    };
    final targetPeak = switch (sound) {
      AmbientSound.rain => 0.62,
      AmbientSound.fireplace => 0.68,
      AmbientSound.meditation => 0.54,
      AmbientSound.off => 0.0,
    };
    return _encodeWav16Mono(samples, targetPeak: targetPeak);
  }

  /// Crossfade circular equal-power para eliminar qualquer clique no loop.
  static Float64List _seamlessLoop(Float64List raw) {
    final out = Float64List(_nSamples);
    for (var i = 0; i < _nSamples; i++) {
      out[i] = raw[i];
    }
    const halfPi = math.pi * 0.5;
    for (var i = 0; i < _nOverlap; i++) {
      final t = i / _nOverlap;
      final fadeIn = math.sin(t * halfPi);
      final fadeOut = math.cos(t * halfPi);
      out[i] = out[i] * fadeIn + raw[_nSamples + i] * fadeOut;
    }
    return out;
  }

  static Float64List _generateRain() {
    final rng = math.Random(42);
    var b0 = 0.0, b1 = 0.0, b2 = 0.0, b3 = 0.0, b4 = 0.0, b5 = 0.0, b6 = 0.0;
    var lp = 0.0;
    var hp = 0.0;
    var prevIn = 0.0;
    const alphaLp = 0.44;
    const alphaHp = 0.955;
    const twoPi = math.pi * 2.0;

    final buf = Float64List(_nTotal);
    for (var i = 0; i < _nTotal; i++) {
      final white = rng.nextDouble() * 2.0 - 1.0;
      b0 = 0.99886 * b0 + white * 0.0555179;
      b1 = 0.99332 * b1 + white * 0.0750759;
      b2 = 0.96900 * b2 + white * 0.1538520;
      b3 = 0.86650 * b3 + white * 0.3104856;
      b4 = 0.55000 * b4 + white * 0.5329522;
      b5 = -0.7616 * b5 - white * 0.0168980;
      final pink = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.08;
      b6 = white * 0.115926;

      lp += alphaLp * (pink - lp);
      hp = alphaHp * (hp + lp - prevIn);
      prevIn = lp;

      final t = i / sampleRate;
      final swell =
          0.88 +
          0.08 * math.sin(twoPi * t / durationSeconds) +
          0.04 * math.sin(twoPi * 2.0 * t / durationSeconds + 1.1);
      buf[i] = hp * swell;
    }

    // Microgotas suaves para dar textura natural de chuva na janela.
    for (var d = 0; d < 200; d++) {
      final start = rng.nextInt(_nTotal - 900);
      final dur = 200 + rng.nextInt(550);
      final freq = 650.0 + rng.nextDouble() * 1350.0;
      final amp = 0.014 + rng.nextDouble() * 0.032;
      var phase = rng.nextDouble() * twoPi;
      for (var j = 0; j < dur; j++) {
        final attack = j < 28 ? j / 28.0 : 1.0;
        final env = attack * math.exp(-j / (dur * 0.25));
        final fInst = freq * (1.0 - 0.12 * (j / dur));
        phase += twoPi * fInst / sampleRate;
        buf[start + j] += math.sin(phase) * env * amp;
      }
    }

    return _seamlessLoop(buf);
  }

  static Float64List _generateFireplace() {
    final rng = math.Random(108);
    var brown = 0.0;
    var lpRumble = 0.0;
    var hpRumble = 0.0;
    var prevRumble = 0.0;
    var b0 = 0.0, b1 = 0.0, b2 = 0.0;
    var lpEmber = 0.0;
    const twoPi = math.pi * 2.0;

    final buf = Float64List(_nTotal);
    for (var i = 0; i < _nTotal; i++) {
      final white = rng.nextDouble() * 2.0 - 1.0;
      brown = (brown + 0.04 * white) / 1.04;
      lpRumble += 0.06 * (brown - lpRumble);
      hpRumble = 0.991 * (hpRumble + lpRumble - prevRumble);
      prevRumble = lpRumble;

      b0 = 0.99 * b0 + white * 0.06;
      b1 = 0.94 * b1 + white * 0.14;
      b2 = 0.78 * b2 + white * 0.22;
      final ember = (b0 + b1 + b2) * 0.045;
      lpEmber += 0.18 * (ember - lpEmber);

      final t = i / sampleRate;
      final flicker =
          0.80 +
          0.12 * math.sin(twoPi * 2.0 * t / durationSeconds) +
          0.08 * math.sin(twoPi * 5.0 * t / durationSeconds + 0.7);
      buf[i] = hpRumble * 3.6 * flicker + lpEmber * (0.75 + 0.25 * flicker);
    }

    // Estalos suaves de lenha (crackles e brasas).
    for (var c = 0; c < 95; c++) {
      final start = rng.nextInt(_nTotal - 700);
      final sharp = rng.nextDouble() < 0.65;
      if (sharp) {
        final dur = 60 + rng.nextInt(180);
        final amp = 0.055 + rng.nextDouble() * 0.15;
        final decay = dur * 0.22;
        var prev = 0.0;
        for (var j = 0; j < dur; j++) {
          final env = math.exp(-j / decay);
          final w = rng.nextDouble() * 2.0 - 1.0;
          final val = w - 0.82 * prev;
          prev = w;
          buf[start + j] += val * env * amp;
        }
      } else {
        final dur = 180 + rng.nextInt(460);
        final amp = 0.045 + rng.nextDouble() * 0.10;
        final freq = 220.0 + rng.nextDouble() * 380.0;
        var phase = rng.nextDouble() * twoPi;
        for (var j = 0; j < dur; j++) {
          final attack = j < 18 ? j / 18.0 : 1.0;
          final env = attack * math.exp(-j / (dur * 0.28));
          phase += twoPi * freq / sampleRate;
          final noise = (rng.nextDouble() * 2.0 - 1.0) * 0.35;
          buf[start + j] += (math.sin(phase) + noise) * env * amp;
        }
      }
    }

    return _seamlessLoop(buf);
  }

  static Float64List _generateMeditation() {
    // Harmonia contemplativa perfeitamente periódica em durationSeconds (10s).
    const baseHz = 1.0 / durationSeconds;
    const twoPi = math.pi * 2.0;

    final voices = <(double, double, int, double, double)>[
      (130.81, 0.24, 1, 0.20, 0.0), // Dó3
      (196.00, 0.22, 1, 0.25, 1.8), // Sol3
      (261.63, 0.20, 2, 0.22, 0.9), // Dó4
      (293.66, 0.10, 1, 0.35, 3.2), // Ré4
      (329.63, 0.11, 1, 0.30, 4.7), // Mi4
      (392.00, 0.10, 2, 0.28, 2.4), // Sol4
      (523.25, 0.04, 1, 0.40, 5.1), // Dó5
    ];

    final partials = <(double, double, int, double, double, double)>[];
    for (final (targetHz, amp, lfoC, lfoD, lfoP) in voices) {
      final k = (targetHz / baseHz).round();
      partials.add((k * baseHz, amp * 0.55, lfoC, lfoD, lfoP, 0.0));
      partials.add(((k + 1) * baseHz, amp * 0.45, lfoC, lfoD, lfoP + 0.6, 1.3));
    }

    // Pré-computa osciladores por rotação fasorial para evitar milhões de
    // chamadas a `math.sin` na primeira geração da trilha de meditação.
    final count = partials.length;
    final pCos = Float64List(count);
    final pSin = Float64List(count);
    final pRe = Float64List(count);
    final pIm = Float64List(count);
    final pAmp = Float64List(count);

    final lCos = Float64List(count);
    final lSin = Float64List(count);
    final lRe = Float64List(count);
    final lIm = Float64List(count);
    final lBase = Float64List(count);
    final lHalfD = Float64List(count);

    for (var j = 0; j < count; j++) {
      final (freq, amp, lfoC, lfoD, lfoP, ph) = partials[j];
      final w = twoPi * freq / sampleRate;
      pCos[j] = math.cos(w);
      pSin[j] = math.sin(w);
      pRe[j] = math.cos(ph);
      pIm[j] = math.sin(ph);
      pAmp[j] = amp;

      final lw = twoPi * lfoC * baseHz / sampleRate;
      lCos[j] = math.cos(lw);
      lSin[j] = math.sin(lw);
      lRe[j] = math.cos(lfoP);
      lIm[j] = math.sin(lfoP);
      lBase[j] = 1.0 - lfoD * 0.5;
      lHalfD[j] = lfoD * 0.5;
    }

    final bCos = math.cos(twoPi * baseHz / sampleRate);
    final bSin = math.sin(twoPi * baseHz / sampleRate);
    var bRe = 1.0;
    var bIm = 0.0;

    final buf = Float64List(_nSamples);
    for (var i = 0; i < _nSamples; i++) {
      final breath = 0.86 + 0.14 * bIm;
      var val = 0.0;
      for (var j = 0; j < count; j++) {
        final lfo = lBase[j] + lHalfD[j] * lIm[j];
        val += pIm[j] * pAmp[j] * lfo;

        final pr = pRe[j];
        final pi = pIm[j];
        pRe[j] = pr * pCos[j] - pi * pSin[j];
        pIm[j] = pi * pCos[j] + pr * pSin[j];

        final lr = lRe[j];
        final li = lIm[j];
        lRe[j] = lr * lCos[j] - li * lSin[j];
        lIm[j] = li * lCos[j] + lr * lSin[j];
      }
      buf[i] = val * breath;

      final nextBRe = bRe * bCos - bIm * bSin;
      bIm = bIm * bCos + bRe * bSin;
      bRe = nextBRe;

      if ((i & 4095) == 4095) {
        final bm = math.sqrt(bRe * bRe + bIm * bIm);
        if (bm > 0) {
          bRe /= bm;
          bIm /= bm;
        }
        for (var j = 0; j < count; j++) {
          final pm = math.sqrt(pRe[j] * pRe[j] + pIm[j] * pIm[j]);
          if (pm > 0) {
            pRe[j] /= pm;
            pIm[j] /= pm;
          }
          final lm = math.sqrt(lRe[j] * lRe[j] + lIm[j] * lIm[j]);
          if (lm > 0) {
            lRe[j] /= lm;
            lIm[j] /= lm;
          }
        }
      }
    }

    return buf;
  }

  static Uint8List _encodeWav16Mono(
    Float64List samples, {
    required double targetPeak,
  }) {
    var peak = 0.0;
    for (var i = 0; i < samples.length; i++) {
      final a = samples[i].abs();
      if (a > peak) peak = a;
    }
    final scale = peak > 1e-9 ? targetPeak / peak : 1.0;

    final dataSize = samples.length * 2;
    final bytes = Uint8List(44 + dataSize);
    final header = ByteData.sublistView(bytes);

    // RIFF header
    bytes.setRange(0, 4, const [0x52, 0x49, 0x46, 0x46]); // RIFF
    header.setUint32(4, 36 + dataSize, Endian.little);
    bytes.setRange(8, 12, const [0x57, 0x41, 0x56, 0x45]); // WAVE

    // fmt chunk
    bytes.setRange(12, 16, const [0x66, 0x6D, 0x74, 0x20]); // "fmt "
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little); // PCM format
    header.setUint16(22, 1, Endian.little); // mono
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, sampleRate * 2, Endian.little); // byte rate
    header.setUint16(32, 2, Endian.little); // block align
    header.setUint16(34, 16, Endian.little); // bits per sample

    // data chunk
    bytes.setRange(36, 40, const [0x64, 0x61, 0x74, 0x61]); // data
    header.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < samples.length; i++) {
      final clamped = (samples[i] * scale).clamp(-1.0, 1.0);
      header.setInt16(44 + i * 2, (clamped * 32767.0).round(), Endian.little);
    }

    return bytes;
  }
}
