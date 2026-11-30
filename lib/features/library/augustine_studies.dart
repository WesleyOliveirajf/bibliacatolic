import '../../data/sources/search_text.dart';

enum AugustineCategory {
  spirituality('Espiritualidade'),
  history('História e Sociedade'),
  scripture('Sagrada Escritura'),
  theology('Teologia e Graça');

  const AugustineCategory(this.label);

  final String label;
}

/// Representa um estudo temático sobre uma obra principal de Santo Agostinho.
class AugustineStudy {
  AugustineStudy({
    required this.id,
    required this.order,
    required this.title,
    required this.latinTitle,
    required this.period,
    required this.category,
    required this.summary,
    required this.structure,
    required this.keyThemes,
    required this.themeExplanations,
    required this.studyParagraphs,
    required this.classicQuote,
    required this.quoteReference,
    required this.scriptureRefs,
    required this.reflectionQuestion,
  });

  final String id;
  final int order;
  final String title;
  final String latinTitle;
  final String period;
  final AugustineCategory category;
  final String summary;
  final List<String> structure;
  final List<String> keyThemes;
  final List<String> themeExplanations;
  final List<String> studyParagraphs;
  final String classicQuote;
  final String quoteReference;
  final List<String> scriptureRefs;
  final String reflectionQuestion;

  late final String _searchIndex = normalizeForSearch(
    '$title $latinTitle $period ${category.label} $summary '
    '${keyThemes.join(' ')} ${structure.join(' ')} ${scriptureRefs.join(' ')}',
  );

  bool matches(String normalizedQuery) => _searchIndex.contains(normalizedQuery);

  ({String explanation, String? scriptureRef}) themeDetail(int index) {
    final explanation = index >= 0 && index < themeExplanations.length
        ? themeExplanations[index]
        : summary;
    final ref = index >= 0 && index < scriptureRefs.length
        ? scriptureRefs[index]
        : (scriptureRefs.isNotEmpty ? scriptureRefs.first : null);
    return (explanation: explanation, scriptureRef: ref);
  }

  List<String> get audioSegments => [
    '$title ($latinTitle), obra de Santo Agostinho, escrita em $period.',
    summary,
    ...studyParagraphs,
    'Citação clássica: $classicQuote ($quoteReference).',
    'Para meditação e estudo: $reflectionQuestion',
  ];
}

/// Guia autoral de estudos sobre as principais obras de Santo Agostinho
/// (Bispo de Hipona, 354–430), com sínteses teológicas e trechos traduzidos
/// diretamente do original latino em domínio público.
class AugustineStudiesCatalog {
  const AugustineStudiesCatalog._();

  static const String portraitAsset = 'assets/patristica/agostinho.jpg';

  static final List<AugustineStudy> studies = List.unmodifiable([
    AugustineStudy(
      id: 'confissoes',
      order: 1,
      title: 'Confissões',
      latinTitle: 'Confessiones',
      period: 'c. 397–400',
      category: AugustineCategory.spirituality,
      summary:
          'Obra autobiográfica e orante em treze livros na qual Agostinho louva '
          'a misericórdia de Deus, narra sua conversão e medita sobre a memória, '
          'o tempo e a criação.',
      structure: [
        'Livros I a IX: infância, juventude, erro maniqueu, encontro com Santo Ambrósio em Milão, conversão no jardim e morte de Santa Mônica.',
        'Livro X: exame da consciência no presente e célebre investigação sobre a memória e a busca da felicidade em Deus.',
        'Livros XI a XIII: meditação sobre o tempo, a eternidade e interpretação espiritual do início do Gênesis.',
      ],
      keyThemes: [
        'Inquietude do coração humano',
        'Conversão e ação da graça',
        'Interioridade e memória',
        'Natureza do tempo e da eternidade',
      ],
      themeExplanations: [
        'Agostinho ensina que o ser humano foi criado para Deus; por isso, nenhum bem finito consegue saciar completamente o desejo profundo do coração.',
        'A conversão no jardim de Milão, ao ouvir "toma e lê" e abrir Romanos 13,13-14, mostra que a mudança interior nasce do encontro entre a Palavra de Deus e a graça.',
        'Na memória — o "vasto palácio interior" — o cristão encontra Deus mais íntimo a si mesmo do que o próprio íntimo (interior intimo meo).',
        'Enquanto Deus habita na eternidade imutável, o tempo humano é distensão da alma entre a memória do passado, a atenção ao presente e a espera do futuro.',
      ],
      studyParagraphs: [
        'Em latim, confessio significa ao mesmo tempo reconhecer os próprios pecados e professar o louvor de Deus. Por isso, as Confissões não são apenas memórias pessoais, mas uma longa oração dirigida ao Senhor.',
        'Agostinho mostra que o mal não é uma substância criada por Deus, mas privação do bem (privatio boni). A inquietação humana nasce do desejo de amar bens passageiros como se fossem absolutos, quando somente Deus satisfaz o coração.',
        'Nos livros finais, a passagem da biografia para a exegese do Gênesis revela que a história pessoal de cada cristão encontra seu sentido pleno dentro da história da criação e da Igreja.',
      ],
      classicQuote:
          'Fizeste-nos para ti, Senhor, e inquieto está o nosso coração enquanto não repousa em ti.',
      quoteReference: 'Confissões, Livro I, 1, 1',
      scriptureRefs: ['Sl 96,4', 'Rm 13,13-14', 'Gn 1,1', 'Mt 7,7'],
      reflectionQuestion:
          'Quais bens passageiros têm ocupado o lugar de Deus na sua rotina e como cultivar o recolhimento interior no dia de hoje?',
    ),
    AugustineStudy(
      id: 'cidade-de-deus',
      order: 2,
      title: 'A Cidade de Deus',
      latinTitle: 'De Civitate Dei',
      period: 'c. 413–426',
      category: AugustineCategory.history,
      summary:
          'Grande síntese de teologia da história escrita após o saque de Roma '
          'em 410, distinguindo a Cidade de Deus da cidade terrena segundo dois '
          'amores fundamentais.',
      structure: [
        'Livros I a V: resposta às acusações pagãs de que o cristianismo causou a queda de Roma.',
        'Livros VI a X: crítica à religião cívica e diálogo com a filosofia platônica sobre a verdadeira mediação de Cristo.',
        'Livros XI a XXII: origem, desenvolvimento histórico e destino eterno das duas cidades.',
      ],
      keyThemes: [
        'As Duas Cidades e os dois amores',
        'Providência divina na história',
        'Paz terrena e paz eterna',
        'Justiça verdadeira em Cristo',
      ],
      themeExplanations: [
        'A humanidade se divide espiritualmente segundo o amor que a governa: o amor a Deus funda a Cidade de Deus; o egoísmo fechado em si funda a cidade terrena.',
        'Mesmo em meio a crises históricas como a queda de Roma, Deus conduz a história sem anular a liberdade humana, orientando tudo para o Reino definitivo.',
        'A paz civil é um bem real que o cristão promove como peregrino, mas só na Jerusalém celeste haverá paz plena e sem ameaça.',
        'Sem dar a Deus o culto e o amor que Lhe são devidos, nenhuma sociedade alcança a justiça perfeita; em Cristo, a verdadeira justiça se torna possível.',
      ],
      studyParagraphs: [
        'Quando Roma foi saqueada pelos visigodos em 410, muitos atribuíram a tragédia ao abandono dos deuses antigos. Agostinho respondeu durante treze anos elaborando a primeira grande teologia cristã da história.',
        'Para ele, toda a humanidade se organiza em duas cidades místicas que caminham misturadas no tempo: a Cidade de Deus, fundada no amor a Deus até o esquecimento de si, e a cidade terrena, movida pelo amor próprio até o desprezo de Deus.',
        'O cristão não despreza a ordem civil, mas vive nela como peregrino: colabora com a paz e a justiça temporais sem absolutizar impérios, sistemas políticos ou projetos humanos.',
      ],
      classicQuote:
          'Dois amores fundaram duas cidades: o amor próprio, levado até o desprezo de Deus, fundou a cidade terrena; o amor a Deus, levado até o desprezo de si, fundou a cidade celeste.',
      quoteReference: 'A Cidade de Deus, Livro XIV, 28',
      scriptureRefs: ['Sl 87,3', 'Hb 11,10', 'Hb 13,14', 'Ap 21,2'],
      reflectionQuestion:
          'Como viver o compromisso concreto com a justiça e o bem comum mantendo o coração livre como peregrino rumo à pátria celeste?',
    ),
    AugustineStudy(
      id: 'doutrina-crista',
      order: 3,
      title: 'Sobre a Doutrina Cristã',
      latinTitle: 'De Doctrina Christiana',
      period: 'c. 397–426',
      category: AugustineCategory.scripture,
      summary:
          'Manual clássico de hermenêutica bíblica e pregação cristã que ensina '
          'como interpretar a Sagrada Escritura sob a regra da fé e do duplo '
          'mandamento da caridade.',
      structure: [
        'Livro I: distinção entre "usar" (uti) as realidades criadas e "fruir" (frui) de Deus, fim último da Escritura.',
        'Livros II e III: estudo dos sinais literais e figurados, línguas bíblicas, contexto e critério da caridade.',
        'Livro IV: arte de anunciar a Palavra com clareza, verdade e testemunho de vida.',
      ],
      keyThemes: [
        'Caridade como chave de leitura bíblica',
        'Distinção entre usar (uti) e fruir (frui)',
        'Sentido literal e sentido figurado',
        'Unidade entre exegese e vida de oração',
      ],
      themeExplanations: [
        'Para Agostinho, toda interpretação fiel da Escritura conduz ao duplo mandamento do amor a Deus e ao próximo; a caridade é a regra maior da leitura bíblica.',
        'Fruir (frui) é repousar no bem supremo que é Deus; usar (uti) é ordenar os bens criados como meios que nos conduzem até Ele.',
        'O leitor da Bíblia precisa discernir quando o texto fala em sentido próprio ou simbólico, evitando tomar figuras por literalismo frio ou distorcer preceitos claros.',
        'Conhecer a Escritura exige estudo sério unido à oração humilde, pois o pregador persuade primeiro pelo testemunho de vida.',
      ],
      studyParagraphs: [
        'Agostinho estabelece um princípio luminoso para qualquer leitor da Bíblia: toda interpretação autêntica das Escrituras deve edificar o amor a Deus e ao próximo. Quem pensa ter entendido um texto bíblico sem crescer na caridade ainda não o compreendeu.',
        'Ele valoriza o estudo sério das línguas, da história, da retórica e da cultura antiga — comparando o bom uso do saber humano ao "ouro dos egípcios" posto a serviço do Evangelho.',
        'No livro final, lembra que a eficácia da pregação e da catequese depende mais da oração e da coerência de vida de quem fala do que do brilho das palavras.',
      ],
      classicQuote:
          'Quem julga ter compreendido as divinas Escrituras, mas com tal compreensão não edifica o duplo amor a Deus e ao próximo, ainda não as compreendeu.',
      quoteReference: 'Sobre a Doutrina Cristã, Livro I, 36, 40',
      scriptureRefs: ['Mt 22,37-40', '1Tm 1,5', '2Tm 3,16-17', 'Lc 24,27'],
      reflectionQuestion:
          'Sua leitura diária da Bíblia tem se traduzido em mais caridade concreta e paciência com as pessoas ao seu redor?',
    ),
    AugustineStudy(
      id: 'trindade',
      order: 4,
      title: 'Sobre a Trindade',
      latinTitle: 'De Trinitate',
      period: 'c. 399–419',
      category: AugustineCategory.theology,
      summary:
          'Tratado dogmático e contemplativo em quinze livros que expõe a fé '
          'bíblica no Deus Uno e Trino e busca seus vestígios na alma humana.',
      structure: [
        'Livros I a IV: testemunho da Sagrada Escritura sobre a igualdade do Pai, do Filho e do Espírito Santo e as missões divinas.',
        'Livros V a VII: linguagem teológica sobre substância e relação nas Pessoas divinas.',
        'Livros VIII a XV: analogias psicológicas da Trindade — sobretudo memória, inteligência e vontade — e contemplação na fé.',
      ],
      keyThemes: [
        'Unidade da essência e distinção das Pessoas',
        'Espírito Santo como vínculo de amor',
        'Imagem de Deus na alma (memória, inteligência, vontade)',
        'Fé que busca compreender',
      ],
      themeExplanations: [
        'Pai, Filho e Espírito Santo possuem a única e mesma essência divina, distinguindo-se somente pelas relações eternas de origem entre si.',
        'O Espírito Santo é contemplado por Agostinho como a comunhão e o dom de amor mútuo entre o Pai e o Filho, derramado nos corações dos fiéis.',
        'A alma humana reflete a Trindade na unidade de suas três faculdades — memória, inteligência e vontade — distintas, mas inseparáveis.',
        'A fé precede a inteligência do mistério: primeiro acolhemos humildemente a revelação bíblica para depois contemplá-la com o coração purificado.',
      ],
      studyParagraphs: [
        'Fruto de vinte anos de maturação teológica, Sobre a Trindade fundamenta a teologia trinitária do Ocidente. Agostinho parte sempre da revelação bíblica: o Filho enviado na Encarnação e o Espírito derramado em Pentecostes revelam quem Deus é eternamente.',
        'Ao contemplar a alma criada à imagem de Deus, ele identifica uma tríade interior: memória, inteligência e vontade (ou amor), distintas entre si, mas inseparáveis em uma única mente.',
        'Ao mesmo tempo, Agostinho adverte com humildade que toda analogia humana permanece infinitamente aquém do mistério divino: a Trindade se conhece plenamente não por curiosidade intelectual, mas purificando o coração no amor.',
      ],
      classicQuote:
          'Vês a Trindade se vês a caridade: eis quem ama, aquilo que é amado e o próprio amor.',
      quoteReference: 'Sobre a Trindade, Livro VIII, 8, 12',
      scriptureRefs: ['Gn 1,26', 'Mt 28,19', 'Jo 14,16-17', '1Jo 4,8'],
      reflectionQuestion:
          'Como você pode oferecer hoje sua memória, inteligência e vontade em união com o Pai, o Filho e o Espírito Santo?',
    ),
    AugustineStudy(
      id: 'enchiridion',
      order: 5,
      title: 'Enchiridion (Fé, Esperança e Caridade)',
      latinTitle: 'Enchiridion ad Laurentium',
      period: 'c. 421',
      category: AugustineCategory.theology,
      summary:
          'Pequeno manual de doutrina católica composto a pedido de Lourenço, '
          'estruturado em torno das três virtudes teologais: fé (Credo), '
          'esperança (Pai-Nosso) e caridade.',
      structure: [
        'Capítulos 1 a 8: sabedoria cristã e síntese das virtudes teologais.',
        'Capítulos 9 a 113: exposição dos artigos do Símbolo dos Apóstolos (a fé).',
        'Capítulos 114 a 122: o Pai-Nosso como escola da esperança e a caridade como plenitude da Lei.',
      ],
      keyThemes: [
        'Símbolo dos Apóstolos',
        'Oração do Pai-Nosso',
        'Virtudes teologais: fé, esperança e caridade',
        'Origem do mal e misericórdia redentora',
      ],
      themeExplanations: [
        'O Credo resume as verdades essenciais da fé católica que iluminam a inteligência e sustentam a comunhão da Igreja.',
        'O Pai-Nosso educa a esperança cristã, ensinando o que devemos pedir a Deus e orientando todos os nossos desejos para o Reino.',
        'Fé, esperança e caridade formam a síntese da vida cristã; entre elas, a caridade é a maior porque permanece eternamente.',
        'O mal não foi criado por Deus, mas nasce da privação do bem; pela misericórdia redentora, Deus é capaz de tirar bens maiores até das provações.',
      ],
      studyParagraphs: [
        'Enchiridion significa literalmente "o que cabe na mão" — um compêndio prático para o cristão leigo recordar o essencial da fé sem se perder em disputas secundárias.',
        'Agostinho organiza toda a vida cristã em três pilares inseparáveis: o que crer (o Credo), o que esperar (o Pai-Nosso) e o que amar (a caridade derramada pelo Espírito Santo).',
        'É nesta obra que ele resume de modo lapidar a providência diante do sofrimento: Deus, sendo sumamente bom, jamais permitiria mal algum em suas obras se não fosse poderoso e bom o bastante para tirar o bem do próprio mal.',
      ],
      classicQuote:
          'Deus todo-poderoso não permitiria que houvesse mal algum em suas obras, se não fosse tão bom e poderoso a ponto de fazer o bem até mesmo a partir do mal.',
      quoteReference: 'Enchiridion, XI',
      scriptureRefs: ['1Cor 13,13', 'Mt 6,9-13', 'Rm 8,28', 'Ef 2,8-10'],
      reflectionQuestion:
          'Entre fé, esperança e caridade, qual virtude precisa ser fortalecida com mais atenção na sua caminhada atual?',
    ),
    AugustineStudy(
      id: 'graca-e-livre-arbitrio',
      order: 6,
      title: 'Sobre a Graça e o Livre-Arbítrio',
      latinTitle: 'De Gratia et Libero Arbitrio',
      period: 'c. 426',
      category: AugustineCategory.theology,
      summary:
          'Escrito dirigido aos monges de Hadrumeto para mostrar que a graça '
          'gratuita de Deus não anula a liberdade humana, mas a cura e capacita '
          'para o bem.',
      structure: [
        'Capítulos 1 a 5: provas bíblicas da existência real do livre-arbítrio e da responsabilidade moral.',
        'Capítulos 6 a 14: necessidade absoluta da graça de Cristo para a salvação e para perseverar no bem.',
        'Capítulos 15 a 24: harmonia entre oração, esforço humano e iniciativa gratuita de Deus.',
      ],
      keyThemes: [
        'Dignidade do livre-arbítrio',
        'Gratuidade da graça salvífica',
        'Oração como reconhecimento da dependência de Deus',
        'Equilíbrio contra o pelagianismo e o fatalismo',
      ],
      themeExplanations: [
        'A Escritura pressupõe que o ser humano é verdadeiramente livre e responsável por suas escolhas diante dos mandamentos de Deus.',
        'Sem a graça gratuita de Cristo, a liberdade ferida pelo pecado não consegue salvar-se nem perseverar no amor perfeito.',
        'Rezar pedindo fidelidade e conversão é a prova concreta de que o bem em nós é dom de Deus atuando com nossa cooperação.',
        'Agostinho rejeita tanto o orgulho de quem dispensa a graça (pelagianismo) quanto a passividade de quem nega a responsabilidade humana.',
      ],
      studyParagraphs: [
        'Nos últimos anos de vida, Agostinho recebeu notícias de monges confundidos: alguns temiam que defender a graça destruísse o livre-arbítrio; outros achavam que o esforço humano bastava para merecer a salvação.',
        'Com serenidade pastoral, o bispo de Hipona mostra que a Escritura afirma ambas as verdades: Deus dá mandamentos porque somos livres, e manda rezar pedindo auxílio porque nossa liberdade ferida pelo pecado precisa da graça para cumprir o que é bom.',
        'A graça, portanto, não oprime a vontade: ela a liberta da escravidão do egoísmo para que ame o bem com alegria verdadeira.',
      ],
      classicQuote:
          'Dá o que ordenas, Senhor, e ordena o que quiseres.',
      quoteReference: 'Fórmula agostiniana (Confissões X, 29; retomada nos debates sobre a graça)',
      scriptureRefs: ['Jo 15,5', 'Fl 2,12-13', '1Cor 4,7', 'Tg 1,17'],
      reflectionQuestion:
          'Você tem confiado apenas no próprio esforço ou tem unido sua responsabilidade diária à oração humilde pedindo a graça de Deus?',
    ),
    AugustineStudy(
      id: 'evangelho-sao-joao-e-salmos',
      order: 7,
      title: 'Tratados sobre São João e os Salmos',
      latinTitle: 'In Ioannis Evangelium · Enarrationes in Psalmos',
      period: 'c. 392–422',
      category: AugustineCategory.scripture,
      summary:
          'Conjunto monumental de homilias pastorais em que Agostinho comenta '
          'versículo por versículo o Evangelho de São João e todos os 150 '
          'Salmos à luz do Cristo Total (Cabeça e Igreja).',
      structure: [
        'Tratados sobre o Evangelho de São João: 124 homilias percorrendo do Prólogo à Ressurreição.',
        'Enarrationes in Psalmos: comentários pregados sobre todos os Salmos, lidos como a voz de Cristo e de sua Igreja.',
        'Chave espiritual: o "Totus Christus" — Cristo Cabeça orando em nós, por nós e conosco.',
      ],
      keyThemes: [
        'Cristo Total (Totus Christus)',
        'Os Salmos como escola de oração da Igreja',
        'Leitura cristológica do Antigo Testamento',
        'Eucaristia e unidade do Corpo de Cristo',
      ],
      themeExplanations: [
        'O "Cristo Total" é Cristo Cabeça unido a todos os batizados que formam seu Corpo: quando a Igreja ora e sofre, Cristo está unido a ela.',
        'Nos Salmos encontramos todos os afetos da alma humana — súplica, louvor, arrependimento e confiança — assumidos na voz de Cristo.',
        'Para Agostinho, o Antigo Testamento se ilumina plenamente no Novo, pois a promessa se cumpre no Verbo feito carne.',
        'A Eucaristia edifica a unidade visível e espiritual da Igreja: recebendo o Corpo de Cristo, tornamo-nos aquilo que recebemos.',
      ],
      studyParagraphs: [
        'Mais do que um pensador de gabinete, Agostinho foi um pastor que pregava quase diariamente ao povo de Hipona. Suas homilias sobre São João e os Salmos são o coração vivo de sua espiritualidade bíblica.',
        'Ao comentar os Salmos, ele ensina que quem reza o Saltério nunca reza sozinho: ora em Cristo Cabeça e em comunhão com todos os membros da Igreja ao longo dos séculos.',
        'Nos Tratados sobre São João, Agostinho aprofunda os sinais de Jesus, o Pão da Vida e o mandamento novo do amor, convidando os fiéis a contemplar a divindade e a humanidade do Verbo encarnado.',
      ],
      classicQuote:
          'Nosso Senhor Jesus Cristo ora por nós como nosso Sacerdote, ora em nós como nossa Cabeça e é invocado por nós como nosso Deus.',
      quoteReference: 'Comentário ao Salmo 85 (86), 1',
      scriptureRefs: ['Jo 1,1-14', 'Jo 6,35', 'Sl 86,1', '1Cor 12,12-27'],
      reflectionQuestion:
          'Ao rezar os Salmos na Liturgia diária, como lembrar que você une sua voz à oração do próprio Cristo e de toda a Igreja?',
    ),
  ]);
}
