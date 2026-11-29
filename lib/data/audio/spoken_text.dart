/// Números de versículo colados ao texto, como em "17Como", "9aChegados" ou
/// "2, 1E". Números seguidos de espaço ("144 mil") são preservados.
final _verseMarker = RegExp(
  r'(?<![0-9A-Za-zÀ-ÿ])(?:\d+,\s?)?(?:'
  // Meio versículo separado da fala, como em '17a “Filho'.
  r'\d+[a-d]\s(?=[“"‘])'
  // Meio versículo colado, como em '9aChegados'.
  r'|\d+[a-d](?=[A-ZÀ-Þ“"‘])'
  // Versículo inteiro, como em '17Como'.
  r'|\d+(?=[A-Za-zÀ-ÿ“"‘]))',
);

/// Asterisco litúrgico usado em salmos para marcar pausa de respiração.
final _psalmAsterisk = RegExp(r'\s*\*\s*');

/// Sinal da cruz intercalado em orações (ex.: "Pelo sinal + da santa cruz").
final _crossSymbol = RegExp(r'\s+\+\s+');

/// Abreviações litúrgicas comuns que motores TTS pronunciam de forma truncada.
final _nossaSenhoraAbbr = RegExp(r'\bN\.\s*Sra\.', caseSensitive: false);
final _conformeAbbr = RegExp(r'\bCf\.\s*', caseSensitive: false);
final _saoAbbr = RegExp(r'\bS\.\s+(?=[A-ZÀ-Þ][a-zà-ÿ]{2,})');

/// Travessões usados para pausas incidentais na leitura.
final _dashPause = RegExp(r'\s*[—–]\s*');

/// Quebras de linha múltiplas ou espaços extras.
final _extraSpaces = RegExp(r'[ \t]{2,}');

/// Texto de uma leitura preparado para soar natural na síntese de voz.
String spokenText(String text) {
  var result = text.replaceAll(_verseMarker, '');
  result = result.replaceAll(_psalmAsterisk, ', ');
  result = result.replaceAll(_crossSymbol, ' ');
  result = result.replaceAll(_nossaSenhoraAbbr, 'Nossa Senhora');
  result = result.replaceAll(_conformeAbbr, 'Conforme ');
  result = result.replaceAll(_saoAbbr, 'São ');
  result = result.replaceAll(_dashPause, ', ');
  result = result.replaceAll(_extraSpaces, ' ');
  return result.trim();
}
