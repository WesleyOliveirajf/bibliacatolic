/// Números de versículo colados ao texto, como em "17Como", "9aChegados" ou
/// "2, 1E". Números seguidos de espaço ("144 mil") e prefixos de livros
/// bíblicos numerados ("1Cor", "2Tm", "2Ts") são preservados.
final _verseMarker = RegExp(
  r'(?<![0-9A-Za-zÀ-ÿ])(?:\d+,\s?)?(?:'
  // Meio versículo separado da fala, como em '17a “Filho'.
  r'\d+[a-d]\s(?=[“"‘])'
  // Meio versículo colado, como em '9aChegados'.
  r'|\d+[a-d](?=[A-ZÀ-Þ“"‘])'
  // Versículo inteiro, como em '17Como', protegendo siglas bíblicas numeradas.
  r'|\d+(?!(?:Cor|Co|Sm|Rs|Cr|Mac|Mc|Tm|Ti|Tim|Ts|Pd|Pe|Jo)\b)(?=[A-Za-zÀ-ÿ“"‘]))',
);

/// Asterisco litúrgico usado em salmos para marcar pausa de respiração.
final _psalmAsterisk = RegExp(r'\s*\*\s*');

/// Sinal da cruz intercalado em orações (ex.: "Pelo sinal + da santa cruz").
final _crossSymbol = RegExp(r'\s+\+\s+');

/// Abreviações litúrgicas e editoriais comuns que motores TTS pronunciam de
/// forma truncada.
final _cicAbbr = RegExp(r'\bCIC\b');
final _sectionRange = RegExp(r'§{1,2}\s*(\d+)\s*[–-]\s*(\d+)');
final _sectionSingle = RegExp(r'§\s*(\d+)');
final _circaAbbr = RegExp(r'\bc\.\s*(?=\d)', caseSensitive: false);
final _santoAbbr = RegExp(r'\bSto\.\s+', caseSensitive: false);
final _santaAbbr = RegExp(r'\bSta\.\s+', caseSensitive: false);
final _nossaSenhoraAbbr = RegExp(r'\bN\.\s*Sra\.', caseSensitive: false);
final _nossoSenhorAbbr = RegExp(r'\bN\.\s*Sr\.(?!a)', caseSensitive: false);
final _conformeAbbr = RegExp(r'\bCf\.\s*', caseSensitive: false);
final _saoAbbr = RegExp(r'\bS\.\s+(?=[A-ZÀ-Þ][a-zà-ÿ]{2,})');
final _capAbbr = RegExp(r'\bcap\.\s*(?=\d)', caseSensitive: false);
final _vvAbbr = RegExp(r'\bvv\.\s*(?=\d)', caseSensitive: false);
final _vAbbr = RegExp(r'\bv\.\s*(?=\d)', caseSensitive: false);

/// Intervalos numéricos (ex.: "397–400", "105–130", "16-17") transformados em "a".
final _numericRange = RegExp(r'(?<!\d-)(\d{1,4})\s*[–-]\s*(\d{1,4})(?!-\d)');

/// Travessões usados para pausas incidentais na leitura.
final _dashPause = RegExp(r'\s*[—–]\s*');

/// Quebras de linha múltiplas ou espaços extras.
final _extraSpaces = RegExp(r'[ \t]{2,}');

const Map<String, String> _bibleBookNames = {
  'Gn': 'Gênesis',
  'Ex': 'Êxodo',
  'Lv': 'Levítico',
  'Nm': 'Números',
  'Dt': 'Deuteronômio',
  'Js': 'Josué',
  'Jz': 'Juízes',
  'Rt': 'Rute',
  '1Sm': 'Primeiro Samuel',
  '2Sm': 'Segundo Samuel',
  '1Rs': 'Primeiro Reis',
  '2Rs': 'Segundo Reis',
  '1Cr': 'Primeiro Crônicas',
  '2Cr': 'Segundo Crônicas',
  'Esd': 'Esdras',
  'Ne': 'Neemias',
  'Tb': 'Tobias',
  'Jdt': 'Judite',
  'Est': 'Ester',
  '1Mc': 'Primeiro Macabeus',
  '2Mc': 'Segundo Macabeus',
  '1Mac': 'Primeiro Macabeus',
  '2Mac': 'Segundo Macabeus',
  'Jó': 'Jó',
  'Sl': 'Salmo',
  'Sal': 'Salmo',
  'Pr': 'Provérbios',
  'Ecl': 'Eclesiastes',
  'Ct': 'Cântico dos Cânticos',
  'Sb': 'Sabedoria',
  'Eclo': 'Eclesiástico',
  'Is': 'Isaías',
  'Jr': 'Jeremias',
  'Lm': 'Lamentações',
  'Br': 'Baruc',
  'Ez': 'Ezequiel',
  'Dn': 'Daniel',
  'Os': 'Oséias',
  'Jl': 'Joel',
  'Am': 'Amós',
  'Ab': 'Abdias',
  'Jn': 'Jonas',
  'Mq': 'Miquéias',
  'Na': 'Naum',
  'Hab': 'Habacuc',
  'Sf': 'Sofonias',
  'Ag': 'Ageu',
  'Zc': 'Zacarias',
  'Ml': 'Malaquias',
  'Mt': 'Mateus',
  'Mc': 'Marcos',
  'Lc': 'Lucas',
  'Jo': 'João',
  'At': 'Atos',
  'Rm': 'Romanos',
  '1Cor': 'Primeira Coríntios',
  '2Cor': 'Segunda Coríntios',
  '1Co': 'Primeira Coríntios',
  '2Co': 'Segunda Coríntios',
  'Gl': 'Gálatas',
  'Ef': 'Efésios',
  'Fl': 'Filipenses',
  'Fp': 'Filipenses',
  'Cl': 'Colossenses',
  '1Ts': 'Primeira Tessalonicenses',
  '2Ts': 'Segunda Tessalonicenses',
  '1Tm': 'Primeira Timóteo',
  '2Tm': 'Segunda Timóteo',
  '1Ti': 'Primeira Timóteo',
  '2Ti': 'Segunda Timóteo',
  '1Tim': 'Primeira Timóteo',
  '2Tim': 'Segunda Timóteo',
  'Tt': 'Tito',
  'Fm': 'Filêmon',
  'Hb': 'Hebreus',
  'Tg': 'Tiago',
  '1Pd': 'Primeira Pedro',
  '2Pd': 'Segunda Pedro',
  '1Pe': 'Primeira Pedro',
  '2Pe': 'Segunda Pedro',
  '1Jo': 'Primeira João',
  '2Jo': 'Segunda João',
  '3Jo': 'Terceira João',
  'Jd': 'Judas',
  'Ap': 'Apocalipse',
};

/// Siglas que coincidem com palavras/artigos comuns em português (ex.: "Os 10
/// mandamentos", "Na 2ª parte", "Ex. 10", "Am") só expandem quando há
/// separador de capítulo e versículo (ex.: "Os 11,1", "Ex 20,1-17").
const Set<String> _ambiguousWithoutVerse = {
  'Os',
  'Ex',
  'Am',
  'Na',
  'At',
  'Ag',
};

final _bibleReference = RegExp(
  r'(?<![0-9A-Za-zÀ-ÿ])'
  r'((?:[1-3](?:Cor|Co|Sm|Rs|Cr|Mac|Mc|Tm|Ti|Tim|Ts|Pd|Pe|Jo))'
  r'|(?:Eclo|Esd|Jdt|Est|Hab|Ecl|Gn|Ex|Lv|Nm|Dt|Js|Jz|Rt|Ne|Tb|Jó|Sl|Sal|Pr|Ct|Sb|Is|Jr|Lm|Br|Ez|Dn|Os|Jl|Am|Ab|Jn|Mq|Na|Sf|Ag|Zc|Ml|Mt|Mc|Lc|Jo|At|Rm|Gl|Ef|Fl|Fp|Cl|Tt|Fm|Hb|Tg|Jd|Ap))'
  r'(?:\.)?\s+(\d{1,3})(?:\s*[,:]\s*(\d{1,3})(?:\s*[–-]\s*(\d{1,3}))?)?'
  r'(?![A-Za-zÀ-ÿ0-9])',
);

const Map<String, String> _romanOrdinals = {
  'I': 'Primeiro',
  'II': 'Segundo',
  'III': 'Terceiro',
  'IV': 'Quarto',
  'V': 'Quinto',
  'VI': 'Sexto',
  'VII': 'Sétimo',
  'VIII': 'Oitavo',
  'IX': 'Nono',
  'X': 'Décimo',
  'XI': 'Onze',
  'XII': 'Doze',
  'XIII': 'Treze',
  'XIV': 'Catorze',
  'XV': 'Quinze',
  'XVI': 'Dezesseis',
  'XVII': 'Dezessete',
  'XVIII': 'Dezoito',
  'XIX': 'Dezenove',
  'XX': 'Vinte',
  'XXI': 'Vinte e Um',
  'XXII': 'Vinte e Dois',
  'XXIII': 'Vinte e Três',
};

final _contextualRoman = RegExp(
  r'\b(Livro|Parte|Tomo|Concílio(?:\s+Vaticano)?|Vaticano|João\s+Paulo|Paulo|Pio|Bento|Leão|Gregório|Inocêncio|Clemente|Urbano|Sisto|Alexandre|Bonifácio|Nicolau|Estêvão)\s+'
  r'(XXIII|XXII|XXI|XX|XIX|XVIII|XVII|XVI|XV|XIV|XIII|XII|XI|X|IX|VIII|VII|VI|V|IV|III|II|I)\b',
);

String _expandBibleReferences(String text) {
  return text.replaceAllMapped(_bibleReference, (match) {
    final abbr = match.group(1)!;
    final chapter = match.group(2)!;
    final verseStart = match.group(3);
    final verseEnd = match.group(4);

    if (verseStart == null && _ambiguousWithoutVerse.contains(abbr)) {
      return match.group(0)!;
    }

    final bookName = _bibleBookNames[abbr];
    if (bookName == null) return match.group(0)!;

    if (abbr == 'Sl' || abbr == 'Sal') {
      if (verseStart == null) return '$bookName $chapter';
      if (verseEnd != null) {
        return '$bookName $chapter, versículos $verseStart a $verseEnd';
      }
      return '$bookName $chapter, versículo $verseStart';
    }

    if (verseStart == null) return '$bookName, capítulo $chapter';
    if (verseEnd != null) {
      return '$bookName, capítulo $chapter, versículos $verseStart a $verseEnd';
    }
    return '$bookName, capítulo $chapter, versículo $verseStart';
  });
}

/// Texto de uma leitura preparado para soar natural na síntese de voz.
///
/// A transformação é idempotente: chamá-la novamente sobre a saída produz o
/// mesmo texto.
String spokenText(String text) {
  var result = _expandBibleReferences(text);
  result = result.replaceAll(_verseMarker, '');
  result = result.replaceAll(_psalmAsterisk, ', ');
  result = result.replaceAll(_crossSymbol, ' ');
  result = result.replaceAll(_cicAbbr, 'Catecismo da Igreja Católica');
  result = result.replaceAllMapped(
    _sectionRange,
    (m) => 'parágrafos ${m.group(1)!} a ${m.group(2)!}',
  );
  result = result.replaceAllMapped(
    _sectionSingle,
    (m) => 'parágrafo ${m.group(1)!}',
  );
  result = result.replaceAll(_circaAbbr, 'por volta de ');
  result = result.replaceAll(_santoAbbr, 'Santo ');
  result = result.replaceAll(_santaAbbr, 'Santa ');
  result = result.replaceAll(_nossaSenhoraAbbr, 'Nossa Senhora');
  result = result.replaceAll(_nossoSenhorAbbr, 'Nosso Senhor');
  result = result.replaceAll(_conformeAbbr, 'Conforme ');
  result = result.replaceAll(_saoAbbr, 'São ');
  result = result.replaceAll(_capAbbr, 'capítulo ');
  result = result.replaceAll(_vvAbbr, 'versículos ');
  result = result.replaceAll(_vAbbr, 'versículo ');
  result = result.replaceAllMapped(
    _contextualRoman,
    (m) => '${m.group(1)!} ${_romanOrdinals[m.group(2)!] ?? m.group(2)!}',
  );
  result = result.replaceAllMapped(
    _numericRange,
    (m) => '${m.group(1)!} a ${m.group(2)!}',
  );
  result = result.replaceAll(_dashPause, ', ');
  result = result.replaceAll(_extraSpaces, ' ');
  return result.trim();
}

/// Divide textos longos em frases naturais dentro de [maxChunkChars] para
/// evitar cortes de síntese e manter entonação fluida em leitores longos.
List<String> splitForNaturalSpeech(String text, {int maxChunkChars = 340}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return const [];
  if (trimmed.length <= maxChunkChars) return [trimmed];

  final sentences = trimmed
      .split(RegExp(r'(?<=[.!?…])\s+'))
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();

  final chunks = <String>[];
  final buffer = StringBuffer();

  void flush() {
    final current = buffer.toString().trim();
    if (current.isNotEmpty) chunks.add(current);
    buffer.clear();
  }

  void appendPiece(String piece) {
    if (buffer.isEmpty) {
      buffer.write(piece);
    } else if (buffer.length + 1 + piece.length <= maxChunkChars) {
      buffer.write(' ');
      buffer.write(piece);
    } else {
      flush();
      buffer.write(piece);
    }
  }

  for (final sentence in sentences) {
    if (sentence.length <= maxChunkChars) {
      appendPiece(sentence);
      continue;
    }

    flush();
    final subParts = sentence
        .split(RegExp(r'(?<=[,;:])\s+'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty);

    for (final sub in subParts) {
      if (sub.length <= maxChunkChars) {
        appendPiece(sub);
        continue;
      }
      flush();
      for (final word in sub.split(RegExp(r'\s+'))) {
        if (word.isEmpty) continue;
        if (word.length > maxChunkChars) {
          flush();
          chunks.add(word);
        } else {
          appendPiece(word);
        }
      }
    }
  }

  flush();
  return chunks;
}
