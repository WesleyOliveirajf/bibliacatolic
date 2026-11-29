class CatholicPrayer {
  const CatholicPrayer({
    required this.id,
    required this.title,
    required this.category,
    required this.text,
  });

  final String id;
  final String title;
  final String category;
  final String text;
}

class PrayerCatalog {
  const PrayerCatalog._();

  static const dailyFallback = CatholicPrayer(
    id: 'daily-saints',
    title: 'Oração a todos os santos',
    category: 'Santo do dia',
    text:
        'Todos os santos e santas de Deus, que contemplais a face do Pai, '
        'intercedei por nós. Ajudai-nos a viver o Evangelho com fé, esperança '
        'e caridade. Acompanhai a Igreja peregrina e conduzi-nos, com vossas '
        'orações, ao encontro de Cristo. Amém.',
  );

  static List<CatholicPrayer> get traditional => const [
    CatholicPrayer(
      id: 'pai-nosso',
      title: 'Pai-Nosso',
      category: 'Orações principais',
      text:
          'Pai nosso que estais nos céus, santificado seja o vosso nome. '
          'Venha a nós o vosso Reino. Seja feita a vossa vontade, assim na '
          'terra como no céu. O pão nosso de cada dia nos dai hoje. Perdoai-nos '
          'as nossas ofensas, assim como nós perdoamos a quem nos tem ofendido. '
          'E não nos deixeis cair em tentação, mas livrai-nos do mal. Amém.',
    ),
    CatholicPrayer(
      id: 'ave-maria',
      title: 'Ave-Maria',
      category: 'Orações principais',
      text:
          'Ave, Maria, cheia de graça, o Senhor é convosco. Bendita sois vós '
          'entre as mulheres e bendito é o fruto do vosso ventre, Jesus. Santa '
          'Maria, Mãe de Deus, rogai por nós, pecadores, agora e na hora de '
          'nossa morte. Amém.',
    ),
    CatholicPrayer(
      id: 'gloria',
      title: 'Glória ao Pai',
      category: 'Orações principais',
      text:
          'Glória ao Pai, ao Filho e ao Espírito Santo. Como era no princípio, '
          'agora e sempre. Amém.',
    ),
    CatholicPrayer(
      id: 'credo',
      title: 'Creio (Símbolo dos Apóstolos)',
      category: 'Profissão de fé',
      text:
          'Creio em Deus Pai todo-poderoso, criador do céu e da terra. E em '
          'Jesus Cristo, seu único Filho, nosso Senhor, que foi concebido pelo '
          'poder do Espírito Santo; nasceu da Virgem Maria; padeceu sob Pôncio '
          'Pilatos, foi crucificado, morto e sepultado; desceu à mansão dos '
          'mortos; ressuscitou ao terceiro dia; subiu aos céus; está sentado à '
          'direita de Deus Pai todo-poderoso, donde há de vir a julgar os vivos '
          'e os mortos. Creio no Espírito Santo, na santa Igreja Católica, na '
          'comunhão dos santos, na remissão dos pecados, na ressurreição da '
          'carne, na vida eterna. Amém.',
    ),
    CatholicPrayer(
      id: 'salve-rainha',
      title: 'Salve-Rainha',
      category: 'Orações marianas',
      text:
          'Salve, Rainha, Mãe de misericórdia, vida, doçura e esperança '
          'nossa, salve! A vós bradamos, os degredados filhos de Eva. A vós '
          'suspiramos, gemendo e chorando neste vale de lágrimas. Eia, pois, '
          'advogada nossa, esses vossos olhos misericordiosos a nós volvei. E '
          'depois deste desterro, mostrai-nos Jesus, bendito fruto do vosso '
          'ventre. Ó clemente, ó piedosa, ó doce sempre Virgem Maria. Rogai por '
          'nós, Santa Mãe de Deus, para que sejamos dignos das promessas de '
          'Cristo. Amém.',
    ),
    CatholicPrayer(
      id: 'santo-anjo',
      title: 'Santo Anjo',
      category: 'Orações do dia a dia',
      text:
          'Santo Anjo do Senhor, meu zeloso guardador, se a ti me confiou a '
          'piedade divina, sempre me rege, guarda, governa e ilumina. Amém.',
    ),
    CatholicPrayer(
      id: 'sao-miguel',
      title: 'Oração a São Miguel Arcanjo',
      category: 'Orações do dia a dia',
      text:
          'São Miguel Arcanjo, defendei-nos no combate; sede o nosso refúgio '
          'contra as maldades e ciladas do demônio. Ordene-lhe Deus, '
          'instantemente o pedimos; e vós, príncipe da milícia celeste, pela '
          'virtude divina, precipitai no inferno a Satanás e aos outros '
          'espíritos malignos que vagueiam pelo mundo para perder as almas. '
          'Amém.',
    ),
    CatholicPrayer(
      id: 'ato-contricao',
      title: 'Ato de contrição',
      category: 'Orações do dia a dia',
      text:
          'Meu Deus, eu me arrependo de todo o coração de vos ter ofendido, '
          'porque sois tão bom e amável. Prometo, com a vossa graça, esforçar-me '
          'para não mais pecar. Meu Jesus, misericórdia. Amém.',
    ),
    CatholicPrayer(
      id: 'lembrai-vos',
      title: 'Lembrai-vos',
      category: 'Orações marianas',
      text:
          'Lembrai-vos, ó piíssima Virgem Maria, que nunca se ouviu dizer que '
          'algum daqueles que têm recorrido à vossa proteção, implorado a vossa '
          'assistência e reclamado o vosso socorro fosse por vós desamparado. '
          'Animado eu, pois, com igual confiança, a vós, Virgem entre todas '
          'singular, como a Mãe recorro, de vós me valho e, gemendo sob o peso '
          'dos meus pecados, me prostro a vossos pés. Não desprezeis as minhas '
          'súplicas, ó Mãe do Filho de Deus humanado, mas dignai-vos de as ouvir '
          'propícia e de me alcançar o que vos rogo. Amém.',
    ),
    CatholicPrayer(
      id: 'angelus',
      title: 'Angelus',
      category: 'Orações do dia a dia',
      text:
          'O Anjo do Senhor anunciou a Maria. E ela concebeu do Espírito '
          'Santo. Ave-Maria.\n\nEis aqui a serva do Senhor. Faça-se em mim '
          'segundo a vossa palavra. Ave-Maria.\n\nE o Verbo se fez carne. E '
          'habitou entre nós. Ave-Maria.\n\nRogai por nós, Santa Mãe de Deus, '
          'para que sejamos dignos das promessas de Cristo.\n\nOremos. Infundi, '
          'Senhor, como vos pedimos, a vossa graça em nossos corações, para que '
          'nós, que pela anunciação do Anjo conhecemos a encarnação de Jesus '
          'Cristo, vosso Filho, cheguemos, por sua paixão e cruz, à glória da '
          'ressurreição. Pelo mesmo Cristo, Senhor nosso. Amém.',
    ),
  ];

  static CatholicPrayer forSaint(String? saintName) {
    final name = saintName?.trim() ?? '';
    if (name.isEmpty || _isDemoPlaceholder(name)) return dailyFallback;

    return CatholicPrayer(
      id: 'daily-saint',
      title: 'Oração a $name',
      category: 'Santo do dia',
      text:
          '$name, fiel discípulo de Cristo, rogai por nós. Ajudai-nos a seguir '
          'o Evangelho com generosidade e a permanecer firmes na fé. Apresentai '
          'a Deus nossas intenções e ensinai-nos, pelo vosso testemunho, a amar '
          'a Cristo e ao próximo. Amém.',
    );
  }

  static bool _isDemoPlaceholder(String name) {
    final normalized = name.toLowerCase();
    return normalized.contains('exemplo') || normalized.contains('demonstra');
  }
}
