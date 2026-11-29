import 'dart:convert';

import 'package:flutter/services.dart';

class Pope {
  Pope.fromJson(Map<String, dynamic> json)
    : number = json['number'] as int,
      name = json['name'] as String,
      period = json['period'] as String,
      birthName = json['birthName'] as String,
      origin = json['origin'] as String,
      history = json['history'] as String,
      current = json['current'] as bool,
      officialUrl = Uri.parse(json['officialUrl'] as String),
      biographyUrl = Uri.parse(json['biographyUrl'] as String),
      image = json['image'] as String,
      imageTitle = json['imageTitle'] as String,
      imageAuthor = json['imageAuthor'] as String,
      imageLicense = json['imageLicense'] as String,
      imageLicenseUrl = switch (json['imageLicenseUrl']) {
        final String url when url.isNotEmpty => Uri.parse(url),
        _ => null,
      },
      imageSource = Uri.parse(json['imageSource'] as String),
      photograph = json['photograph'] as bool;

  final int number;
  final String name;
  final String period;
  final String birthName;
  final String origin;
  final String history;
  final bool current;
  final Uri officialUrl;
  final Uri biographyUrl;
  final String image;
  final String imageTitle;
  final String imageAuthor;
  final String imageLicense;
  final Uri? imageLicenseUrl;
  final Uri imageSource;
  final bool photograph;
  late final String _searchText = _normalize(
    '$name $period $birthName $origin $number',
  );

  String get imageType => photograph ? 'Fotografia' : 'Retrato histórico';

  static Future<List<Pope>> load(AssetBundle bundle) async {
    final json = jsonDecode(
      await bundle.loadString('assets/papas/papas.json'),
    ) as List<dynamic>;
    if (json.isEmpty) throw const FormatException('Catálogo de papas vazio');
    return json
        .map((entry) => Pope.fromJson(entry as Map<String, dynamic>))
        .toList(growable: false);
  }

  bool matches(String query) => _searchText.contains(query);

  static String _normalize(String text) {
    const groups = ['[áàâãä]', '[éèêë]', '[íìîï]', '[óòôõö]', '[úùûü]', 'ç'];
    const letters = ['a', 'e', 'i', 'o', 'u', 'c'];
    var result = text.toLowerCase().trim();
    for (var index = 0; index < groups.length; index++) {
      result = result.replaceAll(RegExp(groups[index]), letters[index]);
    }
    return result;
  }

  static String normalizeQuery(String query) => _normalize(query);
}
