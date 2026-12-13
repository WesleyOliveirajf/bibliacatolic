import 'dart:convert';

import 'package:share_plus/share_plus.dart';

Future<String> saveBook(String filename, String contents) async {
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(utf8.encode(contents), mimeType: 'text/plain')],
      fileNameOverrides: [filename],
    ),
  );
  return result.status == ShareResultStatus.dismissed
      ? 'Salvamento cancelado.'
      : 'Escolha onde salvar ou abrir o livro.';
}
