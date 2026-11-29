import 'dart:convert';

import 'package:flutter/services.dart';

/// Fonte de dados local baseada nos arquivos JSON em `assets/demo/`.
///
/// Permite injetar um [AssetBundle] customizado em testes e facilita a futura
/// adição de uma fonte remota (Supabase) na camada de repositórios.
class LocalDemoDataSource {
  LocalDemoDataSource({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  Map<String, dynamic>? _todayCache;
  Map<String, dynamic>? _bibleCache;
  Map<String, dynamic>? _libraryCache;

  Future<Map<String, dynamic>> loadTodayJson() async {
    return _todayCache ??= await _loadJsonMap('assets/demo/today_demo.json');
  }

  Future<Map<String, dynamic>> loadBibleJson() async {
    return _bibleCache ??= await _loadJsonMap('assets/demo/bible_demo.json');
  }

  Future<Map<String, dynamic>> loadLibraryJson() async {
    return _libraryCache ??= await _loadJsonMap(
      'assets/demo/library_demo.json',
    );
  }

  Future<Map<String, dynamic>> _loadJsonMap(String assetPath) async {
    final raw = await _bundle.loadString(assetPath, cache: false);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Formato JSON inválido em $assetPath.');
    }
    return decoded;
  }
}
