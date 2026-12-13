import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A página HTML é a primeira coisa que o navegador e o leitor de tela leem.
void main() {
  final html = File('web/index.html').readAsStringSync();

  test('declara o idioma, o título e a descrição', () {
    expect(html, startsWith('<!DOCTYPE html>'));
    expect(html, contains('<html lang="pt-BR">'));
    expect(html, contains('<meta charset="UTF-8">'));
    expect(html, matches(RegExp(r'<title>\s*\S.*</title>')));
    expect(html, matches(RegExp(r'<meta name="description" content="[^"]+">')));
  });

  test('não impede o usuário de ampliar a página', () {
    final viewport = RegExp(r'<meta name="viewport" content="([^"]+)">')
        .firstMatch(html)![1]!;
    expect(viewport, contains('width=device-width'));
    expect(viewport, isNot(contains('user-scalable')));
    expect(viewport, isNot(contains('maximum-scale')));
  });

  test('explica o que fazer sem JavaScript', () {
    expect(html, matches(RegExp(r'<noscript>\s*<p>.+</p>\s*</noscript>')));
  });
}
