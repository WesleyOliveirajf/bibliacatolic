import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/liturgy_models.dart';
import '../repositories/liturgy_repository.dart';
import 'gospel_reflection_source.dart';
import 'liturgical_calendar.dart';
import 'local_demo_data_source.dart';
import 'saint_catalog.dart';

/// Leituras do dia pela API Liturgia Diária (v2).
///
/// <https://github.com/Dancrf/liturgia-diaria>
///
/// Os textos das leituras ficam apenas em memória. A reflexão, quando
/// disponível, vem do servidor e usa o Evangelho do dia como base.
class RemoteLiturgyRepository implements ProgressiveLiturgyRepository {
  RemoteLiturgyRepository(
    this._localSource, {
    http.Client? client,
    this.reflections,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  static const sourceCredit =
      'Fonte: API Liturgia Diária, a partir do Lecionário. Uso em teste.';

  final LocalDemoDataSource _localSource;
  final http.Client _client;
  final GospelReflectionSource? reflections;
  final Duration timeout;
  final Map<DateTime, Future<LiturgicalDay?>> _cache = {};
  final Map<DateTime, Future<DailyReflection?>> _reflectionCache = {};

  @override
  Future<LiturgicalDay?> fetchReadings(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return _cache[day] ??= _loadAndKeep(day);
  }

  @override
  Future<LiturgicalDay?> fetchDay(DateTime date) async {
    final day = await fetchReadings(date);
    final source = reflections;
    if (day == null || source == null) return day;
    final key = DateTime(date.year, date.month, date.day);
    final pending = _reflectionCache[key] ??= Future<DailyReflection?>.sync(
      () => source.load(key),
    );
    try {
      final reflection = await pending;
      if (reflection == null) {
        if (identical(_reflectionCache[key], pending)) {
          _reflectionCache.remove(key);
        }
        return day;
      }
      return day.withReflection(reflection);
    } catch (_) {
      if (identical(_reflectionCache[key], pending)) {
        _reflectionCache.remove(key);
      }
      return day;
    }
  }

  /// Só respostas com conteúdo ficam em cache; falhas podem ser repetidas.
  Future<LiturgicalDay?> _loadAndKeep(DateTime date) async {
    var keep = false;
    try {
      final result = await _load(date);
      keep = result != null;
      return result;
    } finally {
      // O descarte espera o registro no cache, feito após o primeiro `await`.
      if (!keep) _cache.remove(date);
    }
  }

  Future<LiturgicalDay?> _load(DateTime date) async {
    final uri = Uri.https('liturgia.up.railway.app', '/v2/', {
      'dia': '${date.day}',
      'mes': '${date.month}',
      'ano': '${date.year}',
    });
    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw http.ClientException(
        'A API respondeu ${response.statusCode}.',
        uri,
      );
    }

    final json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! Map<String, dynamic> ||
        json['leituras'] is! Map<String, dynamic>) {
      throw const FormatException('Resposta inesperada da API de liturgia.');
    }
    final expected =
        '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';
    if (json['data'] != expected) {
      // Nunca exibe a liturgia de outra data no lugar da solicitada.
      throw const FormatException('A API devolveu uma data diferente.');
    }

    final readings = _readings(json['leituras'] as Map<String, dynamic>);
    if (readings.isEmpty) return null;

    final demo = await _localSource.loadTodayJson();
    final title = _text(json['liturgia']);
    final color = _text(json['cor']);
    final colorHex = _colors[color.toLowerCase()];
    final prayers = json['oracoes'];
    final collectPrayer = prayers is Map<String, dynamic>
        ? _text(prayers['coleta'])
        : '';
    final saint = SaintCatalog.forDate(
      date,
      celebrationTitle: title,
      collectPrayer: collectPrayer,
    );
    return LiturgicalDay.fromJson({
      ...celebrationForDate(date),
      // O calendário local não cobre santos; a celebração da API prevalece.
      if (title.isNotEmpty) ...{
        'celebrationTitle': title,
        'celebrationRank': '',
      },
      if (colorHex != null) ...{
        'liturgicalColorName': color,
        'liturgicalColorHex': colorHex,
      },
      'saintOfTheDay': saint.name,
      'saint': saint.toJson(),
      'isDemo': false,
      'sourceNotice':
          'API Liturgia Diária, um projeto independente, com textos do '
          'Lecionário. Uso em teste, sem autorização para publicação.',
      'readings': readings,
      'reflection': demo['reflection'],
      'isReflectionDemo': true,
      'reflectionNotice':
          'A reflexão ainda é um texto de demonstração e não acompanha as '
          'leituras do dia.',
    });
  }

  /// Converte os grupos da API na ordem em que são proclamados.
  List<Map<String, dynamic>> _readings(Map<String, dynamic> groups) {
    const order = {
      'primeiraLeitura': '1ª Leitura',
      'salmo': 'Salmo Responsorial',
      'segundaLeitura': '2ª Leitura',
      'extras': 'Leitura adicional',
      'evangelho': 'Evangelho',
    };
    final result = <Map<String, dynamic>>[];

    for (final MapEntry(key: group, value: label) in order.entries) {
      final raw = groups[group];
      if (raw is! List) continue;
      final items = raw.whereType<Map<String, dynamic>>().toList();

      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        final refrain = _text(item['refrao']);
        final paragraphs = [
          if (refrain.isNotEmpty) 'Refrão: $refrain',
          ..._paragraphs(_text(item['texto'])),
        ];
        if (paragraphs.isEmpty) continue;

        // Nos extras, a própria API nomeia o item (ex.: "Terceira Leitura").
        var kind = label;
        if (group == 'extras') {
          if (_text(item['tipo']).isNotEmpty) kind = _text(item['tipo']);
        } else if (items.length > 1) {
          kind = '$label (${i + 1} de ${items.length})';
        }
        final title = _text(item['titulo']);

        result.add({
          'id': 'api-$group-$i',
          'kind': kind,
          'reference': _text(item['referencia']),
          'title': title.isNotEmpty
              ? title
              : (refrain.isNotEmpty ? refrain : kind),
          'sourceCredit': sourceCredit,
          'paragraphs': paragraphs,
        });
      }
    }
    return result;
  }

  /// Quebra o texto em trechos curtos, confortáveis para ler e ouvir.
  static List<String> _paragraphs(String text, {int maxLength = 700}) {
    final result = <String>[];
    for (final line in text.split('\n')) {
      var current = '';
      for (final sentence in line.trim().split(RegExp(r'(?<=[.!?”])\s+'))) {
        if (current.isNotEmpty &&
            current.length + sentence.length + 1 > maxLength) {
          result.add(current);
          current = '';
        }
        current = current.isEmpty ? sentence : '$current $sentence';
      }
      if (current.isNotEmpty) result.add(current);
    }
    return result;
  }

  static const _colors = {
    'roxo': '#6A3D8A',
    'verde': '#417454',
    'branco': '#F2E8D2',
    'vermelho': '#A42C32',
    'rosa': '#B5657F',
  };

  static String _text(Object? value) => value is String ? value.trim() : '';

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
