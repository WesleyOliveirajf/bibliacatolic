import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/liturgy_models.dart';
import 'supabase_config.dart';

/// Busca a reflexão guardada no servidor. A geração com o Gemini acontece lá,
/// uma vez para cada Evangelho do dia.
class GospelReflectionSource {
  GospelReflectionSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<DailyReflection?> load(DateTime date) async {
    final iso =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    try {
      final response = await _client
          .post(
            Uri.parse('${SupabaseConfig.url}/functions/v1/daily-reflection'),
            headers: {
              'apikey': SupabaseConfig.publishableKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'date': iso}),
          )
          // Maior que o prazo da chamada à IA no servidor (50 s).
          .timeout(const Duration(seconds: 75));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final reflection = data is Map<String, dynamic>
          ? data['reflection']
          : null;
      if (reflection is! Map<String, dynamic>) return null;
      final parsed = DailyReflection.fromJson(reflection);
      if (parsed.title.isEmpty || parsed.body.isEmpty) return null;
      return parsed;
    } catch (_) {
      return null;
    }
  }
}
