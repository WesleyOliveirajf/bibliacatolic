import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/library_models.dart';
import '../repositories/library_repository.dart';
import 'local_demo_data_source.dart';
import 'supabase_config.dart';

/// Biblioteca conectada ao Supabase para exibir catecismos publicados no banco
/// (como o Catecismo Maior de São Pio X em domínio público), mantendo as
/// coleções planejadas locais abaixo.
class SupabaseLibraryRepository implements LibraryRepository {
  SupabaseLibraryRepository({
    LocalDemoDataSource? localFallback,
    this.url = SupabaseConfig.url,
    this.publishableKey = SupabaseConfig.publishableKey,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _localFallback = localFallback ?? LocalDemoDataSource(),
       _client = client ?? http.Client();

  static const searchLimit = 50;
  static const minTextSearchLength = 2;

  final LocalDemoDataSource _localFallback;
  final String url;
  final String publishableKey;
  final Duration timeout;
  final http.Client _client;

  Future<LibraryCatalog>? _catalog;
  final Map<String, Future<List<CatechismEntry>>> _sectionEntries = {};

  @override
  Future<LibraryCatalog> fetchCatalog() async {
    final pending = _catalog ??= _loadCatalog();
    try {
      return await pending;
    } catch (_) {
      if (identical(_catalog, pending)) _catalog = null;
      rethrow;
    }
  }

  @override
  Future<List<CatechismEntry>> fetchCatechismEntries({
    required String editionId,
    required String sectionCode,
  }) async {
    final key = '$editionId/$sectionCode';
    final pending = _sectionEntries[key] ??= _loadSectionEntries(
      editionId,
      sectionCode,
    );
    try {
      return await pending;
    } catch (_) {
      if (identical(_sectionEntries[key], pending)) {
        _sectionEntries.remove(key);
      }
      rethrow;
    }
  }

  @override
  Future<List<CatechismEntry>> searchCatechism({
    required String editionId,
    required String query,
  }) async {
    final term = query.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (term.isEmpty) return const [];

    // Busca direta pelo número da pergunta/parágrafo (ex.: "18", "#18", "q 18").
    final numberMatch = RegExp(r'^(?:#|q\.?|p\.?|§)?\s*(\d{1,4})$', caseSensitive: false)
        .firstMatch(term);
    if (numberMatch != null) {
      final number = int.parse(numberMatch[1]!);
      final rows = await _get('catechism_entries', {
        'select':
            'edition_id,section_code,entry_number,entry_kind,question_text,body_text',
        'edition_id': 'eq.$editionId',
        'entry_number': 'eq.$number',
        'order': 'entry_number',
      });
      return rows.map(_entry).toList();
    }

    if (term.length < minTextSearchLength) return const [];

    final pattern = term
        .replaceAll('*', ' ')
        .replaceAll(',', ' ')
        .replaceAll('(', ' ')
        .replaceAll(')', ' ')
        .replaceAllMapped(RegExp(r'[\\%_]'), (match) => '\\${match[0]}');

    final rows = await _get('catechism_entries', {
      'select':
          'edition_id,section_code,entry_number,entry_kind,question_text,body_text',
      'edition_id': 'eq.$editionId',
      'or': '(question_text.ilike.*$pattern*,body_text.ilike.*$pattern*)',
      'order': 'entry_number',
      'limit': '$searchLimit',
    });
    return rows.map(_entry).toList();
  }

  Future<LibraryCatalog> _loadCatalog() async {
    final responses = await Future.wait([
      _get('text_editions', {
        'select':
            'id,title,language_code,text_available,license_name,license_url,'
            'source_url,source_version,attribution,notes',
        'content_kind': 'eq.catechism',
        'order': 'title',
      }),
      _get('catechism_sections', {
        'select':
            'edition_id,section_code,parent_section_code,section_order,'
            'section_level,title,subtitle',
        'order': 'edition_id,section_order',
      }),
    ]);
    final [editionRows, sectionRows] = responses;

    final catechisms = [
      for (final row in editionRows)
        _edition(row, [
          for (final sec in sectionRows)
            if (sec['edition_id'] == row['id']) _section(sec),
        ]),
    ];

    // Edições com texto legível aparecem primeiro.
    final orderedCatechisms = [
      ...catechisms.where((item) => item.textAvailable),
      ...catechisms.where((item) => !item.textAvailable),
    ];

    var plannedCollections = const <LibraryCollection>[];
    try {
      final localJson = await _localFallback.loadLibraryJson();
      final localCatalog = LibraryCatalog.fromJson(localJson);
      // Mantém apenas as coleções ainda não presentes no catálogo remoto.
      plannedCollections = localCatalog.collections
          .where((item) => item.id != 'cic')
          .toList();
    } catch (_) {
      plannedCollections = const [];
    }

    return LibraryCatalog(
      isDemo: false,
      demoNotice: '',
      collections: plannedCollections,
      catechisms: orderedCatechisms,
    );
  }

  Future<List<CatechismEntry>> _loadSectionEntries(
    String editionId,
    String sectionCode,
  ) async {
    final rows = await _get('catechism_entries', {
      'select':
          'edition_id,section_code,entry_number,entry_kind,question_text,body_text',
      'edition_id': 'eq.$editionId',
      'section_code': 'eq.$sectionCode',
      'order': 'entry_number',
    });
    return rows.map(_entry).toList();
  }

  Future<List<Map<String, dynamic>>> _get(
    String table,
    Map<String, String> query,
  ) async {
    final uri = Uri.parse(
      '$url/rest/v1/$table',
    ).replace(queryParameters: query);
    final response = await _client
        .get(uri, headers: {'apikey': publishableKey})
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw http.ClientException(
        'O banco respondeu ${response.statusCode}.',
        uri,
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException('Resposta inesperada do banco.');
    }
    return decoded.cast<Map<String, dynamic>>();
  }

  static CatechismEdition _edition(
    Map<String, dynamic> row,
    List<CatechismSection> sections,
  ) {
    final available = row['text_available'] == true && sections.isNotEmpty;
    return CatechismEdition(
      id: row['id'] as String,
      title: row['title'] as String,
      languageCode: row['language_code'] as String? ?? 'pt-BR',
      textAvailable: available,
      licenseName: row['license_name'] as String? ?? '',
      licenseUrl: row['license_url'] as String? ?? '',
      sourceUrl: row['source_url'] as String? ?? '',
      sourceVersion: row['source_version'] as String? ?? '',
      attribution: row['attribution'] as String? ?? '',
      notes: row['notes'] as String? ?? '',
      sections: available ? sections : const [],
    );
  }

  static CatechismSection _section(Map<String, dynamic> row) =>
      CatechismSection(
        editionId: row['edition_id'] as String,
        sectionCode: row['section_code'] as String,
        parentSectionCode: row['parent_section_code'] as String?,
        sectionOrder: row['section_order'] as int,
        sectionLevel: row['section_level'] as int? ?? 1,
        title: row['title'] as String,
        subtitle: row['subtitle'] as String? ?? '',
      );

  static CatechismEntry _entry(Map<String, dynamic> row) => CatechismEntry(
    editionId: row['edition_id'] as String,
    sectionCode: row['section_code'] as String,
    entryNumber: row['entry_number'] as int,
    entryKind: row['entry_kind'] as String? ?? 'qa',
    questionText: row['question_text'] as String?,
    bodyText: row['body_text'] as String,
  );
}
