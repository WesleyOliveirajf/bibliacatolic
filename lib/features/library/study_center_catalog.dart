/// Modelos e catálogo didático do Centro de Estudo Bíblico e Católico.
///
/// Reúne trilhas progressivas com lições estruturadas, mini-revisão interativa,
/// glossário bíblico-católico e perguntas frequentes da fé.
enum StudyLevel {
  beginner('Iniciante'),
  essential('Essencial'),
  intermediate('Intermediário');

  const StudyLevel(this.label);

  final String label;
}

class StudyLessonSection {
  const StudyLessonSection({required this.heading, required this.body});

  final String heading;
  final String body;
}

class StudyQuizQuestion {
  const StudyQuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

class StudyLesson {
  const StudyLesson({
    required this.id,
    required this.number,
    required this.title,
    required this.durationMinutes,
    required this.summary,
    required this.anchorReference,
    required this.anchorQuote,
    required this.additionalReferences,
    required this.sections,
    required this.churchTeaching,
    required this.cicReference,
    required this.quiz,
    required this.prayer,
  });

  final String id;
  final int number;
  final String title;
  final int durationMinutes;
  final String summary;
  final String anchorReference;
  final String anchorQuote;
  final List<String> additionalReferences;
  final List<StudyLessonSection> sections;
  final String churchTeaching;
  final String cicReference;
  final List<StudyQuizQuestion> quiz;
  final String prayer;
}

class StudyTrack {
  const StudyTrack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.level,
    required this.estimatedMinutes,
    required this.lessons,
  });

  final String id;
  final String title;
  final String subtitle;
  final StudyLevel level;
  final int estimatedMinutes;
  final List<StudyLesson> lessons;

  List<String> get lessonIds => lessons.map((l) => l.id).toList();
}

enum GlossaryCategory {
  all('Todos'),
  scripture('Escritura'),
  doctrine('Doutrina'),
  liturgy('Liturgia'),
  spirituality('Espiritualidade');

  const GlossaryCategory(this.label);

  final String label;
}

class StudyGlossaryEntry {
  const StudyGlossaryEntry({
    required this.id,
    required this.term,
    required this.category,
    required this.definition,
    this.exampleOrNote,
    this.bibleReference,
  });

  final String id;
  final String term;
  final GlossaryCategory category;
  final String definition;
  final String? exampleOrNote;
  final String? bibleReference;
}

class StudyFaqItem {
  const StudyFaqItem({
    required this.id,
    required this.question,
    required this.shortAnswer,
    required this.explanation,
    required this.bibleReferences,
    required this.cicReference,
  });

  final String id;
  final String question;
  final String shortAnswer;
  final String explanation;
  final List<String> bibleReferences;
  final String cicReference;
}

class StudyCenterCatalog {
  const StudyCenterCatalog._();

  static List<String> get allLessonIds => [
    for (final track in tracks) ...track.lessonIds,
  ];

  static const List<StudyTrack> tracks = [
    StudyTrack(
      id: 'como-ler-a-biblia',
      title: 'Como ler a Bíblia como católico',
      subtitle:
          'Estrutura dos 73 livros, Tradição e Magistério, os quatro sentidos da '
          'Escritura e a prática da Lectio Divina.',
      level: StudyLevel.beginner,
      estimatedMinutes: 25,
      lessons: [
        StudyLesson(
          id: 'biblia-1-estrutura',
          number: 1,
          title: 'Uma biblioteca inspirada: os 73 livros da Bíblia',
          durationMinutes: 6,
          summary:
              'Entenda como a Bíblia está organizada entre Antigo e Novo '
              'Testamento e por que a Igreja lê cada livro em unidade com Cristo.',
          anchorReference: '2Tm 3,16-17',
          anchorQuote:
              '«Toda a Escritura é inspirada por Deus e útil para ensinar, '
              'repreender, corrigir e formar na justiça.»',
          additionalReferences: ['Gn 1,1', 'Lc 24,27', 'Jo 20,31'],
          sections: [
            StudyLessonSection(
              heading: 'Mais que um livro, uma biblioteca',
              body:
                  'A palavra "Bíblia" vem do grego ta biblia ("os livros"). A '
                  'Bíblia católica reúne 73 livros escritos ao longo de mais de '
                  'mil anos: 46 no Antigo Testamento (que preparam a vinda do '
                  'Messias) e 27 no Novo Testamento (que anunciam Jesus Cristo, '
                  'sua Igreja e a vida no Espírito).',
            ),
            StudyLessonSection(
              heading: 'Deus é o autor principal; os hagiógrafos são autores verdadeiros',
              body:
                  'A fé católica ensina que Deus inspirou os autores humanos sem '
                  'anular sua inteligência, língua ou gênero literário. Por isso, '
                  'um salmo é poesia rezada, os Evangelhos são testemunhos '
                  'históricos de fé e o Apocalipse usa linguagem simbólica. '
                  'Ler bem a Bíblia começa por respeitar o gênero de cada livro.',
            ),
          ],
          churchTeaching:
              'O Catecismo recorda que Cristo é a Palavra única da Sagrada '
              'Escritura: "O Novo Testamento está escondido no Antigo, e o '
              'Antigo se torna claro no Novo" (Santo Agostinho).',
          cicReference: 'CIC § 105–130',
          quiz: [
            StudyQuizQuestion(
              question: 'Quantos livros compõem o cânon católico da Bíblia?',
              options: [
                '66 livros (39 no AT e 27 no NT)',
                '73 livros (46 no AT e 27 no NT)',
                '50 livros (25 no AT e 25 no NT)',
              ],
              correctIndex: 1,
              explanation:
                  'O cânon católico acolhe 46 livros do Antigo Testamento '
                  '(incluindo os sete deuterocanônicos da Septuaginta) e 27 do '
                  'Novo Testamento, totalizando 73 livros.',
            ),
            StudyQuizQuestion(
              question: 'Por que é importante reconhecer o gênero literário de um livro bíblico?',
              options: [
                'Para compreender o que o autor sagrado quis realmente afirmar',
                'Para escolher quais livros devem ser ignorados',
                'Porque todos os livros da Bíblia foram escritos como poemas',
              ],
              correctIndex: 0,
              explanation:
                  'A verdade é expressa de modos diferentes em narrativas '
                  'históricas, profecias, parábolas e salmos (CIC § 110).',
            ),
          ],
          prayer:
              'Senhor Jesus, Palavra viva do Pai, abre minha inteligência para '
              'compreender as Escrituras e dá-me um coração dócil para viver o '
              'que eu ler. Amém.',
        ),
        StudyLesson(
          id: 'biblia-2-tradicao-magisterio',
          number: 2,
          title: 'Escritura, Tradição e Magistério',
          durationMinutes: 6,
          summary:
              'Descubra como a Palavra de Deus chega até nós de modo íntegro '
              'pela união viva entre Bíblia, Sagrada Tradição e Magistério.',
          anchorReference: '2Ts 2,15',
          anchorQuote:
              '«Portanto, irmãos, permanecei firmes e guardai as tradições que '
              'aprendestes, seja por nossa palavra, seja por nossa carta.»',
          additionalReferences: ['1Tm 3,15', 'Mt 28,19-20', 'At 8,30-31'],
          sections: [
            StudyLessonSection(
              heading: 'A Igreja veio antes do Novo Testamento escrito',
              body:
                  'Jesus não mandou escrever um livro primeiro; Ele fundou uma '
                  'comunidade apostólica viva e ordenou: "Ide e ensinai". Os '
                  'Evangelhos e as Cartas nasceram dentro da Igreja, e foi o '
                  'discernimento da própria Igreja (nos concílios do século IV) '
                  'que reconheceu quais livros pertenciam ao cânon bíblico.',
            ),
            StudyLessonSection(
              heading: 'Três realidades inseparáveis',
              body:
                  '1) A Sagrada Escritura é a Palavra de Deus posta por escrito. '
                  '2) A Sagrada Tradição transmite integralmente a fé pregada '
                  'pelos Apóstolos na liturgia e na vida da Igreja. '
                  '3) O Magistério (o Papa e os Bispos em comunhão com ele) não '
                  'está acima da Palavra de Deus, mas a seu serviço, para guardá-la '
                  'e interpretá-la autenticamente.',
            ),
          ],
          churchTeaching:
              'A Constituição Dei Verbum (§ 10) ensina que Sagrada Tradição, '
              'Sagrada Escritura e Magistério estão de tal modo ligados que '
              'nenhum deles subsiste sem os outros.',
          cicReference: 'CIC § 80–95',
          quiz: [
            StudyQuizQuestion(
              question: 'Qual é o papel do Magistério diante da Palavra de Deus?',
              options: [
                'Criar revelações novas diferentes das dos Apóstolos',
                'Servir, guardar e interpretar autenticamente a Palavra de Deus',
                'Substituir a leitura pessoal da Bíblia pelos fiéis',
              ],
              correctIndex: 1,
              explanation:
                  'O Magistério não está acima da Palavra de Deus, mas a seu '
                  'serviço, ensinando apenas o que foi transmitido (CIC § 86).',
            ),
          ],
          prayer:
              'Espírito Santo, que guias a Igreja na verdade plena, conserva-me '
              'na comunhão dos Apóstolos e no amor fiel à Palavra de Deus. Amém.',
        ),
        StudyLesson(
          id: 'biblia-3-quatro-sentidos',
          number: 3,
          title: 'Os quatro sentidos da Sagrada Escritura',
          durationMinutes: 6,
          summary:
              'Aprenda o método clássico da Igreja para ler cada passagem em '
              'profundidade: literal, alegórico, moral e anagógico.',
          anchorReference: 'Lc 24,27',
          anchorQuote:
              '«E, começando por Moisés e por todos os Profetas, explicou-lhes '
              'o que constava a respeito dele em todas as Escrituras.»',
          additionalReferences: ['1Cor 10,1-4', 'Ex 12,7-13', 'Jo 1,29'],
          sections: [
            StudyLessonSection(
              heading: '1. Sentido Literal (a base de todos)',
              body:
                  'É o sentido diretamente expresso pelas palavras do texto '
                  'sagrado, descoberto pela leitura atenta do contexto histórico '
                  'e literário. Todos os outros sentidos espirituais se apoiam '
                  'no sentido literal.',
            ),
            StudyLessonSection(
              heading: '2, 3 e 4. Os três sentidos espirituais',
              body:
                  '• Alegórico (ou tipológico): lê os acontecimentos à luz de '
                  'Cristo (ex.: a travessia do Mar Vermelho prefigura o Batismo). '
                  '• Moral: mostra como o texto orienta nossa conduta hoje. '
                  '• Anagógico: eleva nosso olhar para a pátria celeste e a vida '
                  'eterna (ex.: Jerusalém como imagem da Jerusalém do Céu).',
            ),
          ],
          churchTeaching:
              'Um dístico medieval citado no Catecismo resume: "A letra ensina '
              'os fatos; a alegoria, o que crer; a moral, o que fazer; a '
              'anagogia, para onde tender."',
          cicReference: 'CIC § 115–119',
          quiz: [
            StudyQuizQuestion(
              question: 'Ver o Cordeiro Pascal do Êxodo como prefiguração de Cristo na Cruz é um exemplo de sentido:',
              options: ['Alegórico (tipológico)', 'Apenas gramatical', 'Anagógico'],
              correctIndex: 0,
              explanation:
                  'O sentido alegórico reconhece como fatos e personagens do '
                  'Antigo Testamento apontam para Cristo e os sacramentos.',
            ),
          ],
          prayer:
              'Senhor, que no caminho de Emaús fizeste arder o coração dos '
              'discípulos ao explicar as Escrituras, revela-me tua presença em '
              'cada página da Bíblia. Amém.',
        ),
        StudyLesson(
          id: 'biblia-4-lectio-divina',
          number: 4,
          title: 'Lectio Divina: ler a Bíblia rezando',
          durationMinutes: 7,
          summary:
              'Um roteiro simples de 15 minutos em quatro passos para transformar '
              'o estudo bíblico em encontro pessoal com Deus.',
          anchorReference: 'Sl 119,105',
          anchorQuote:
              '«Lâmpada para os meus passos é a tua palavra, e luz no meu caminho.»',
          additionalReferences: ['Lc 2,19', 'Rm 12,2', 'Tg 1,22'],
          sections: [
            StudyLessonSection(
              heading: 'Os quatro degraus tradicionais',
              body:
                  '1) Lectio (Leitura): leia devagar um trecho curto (ex.: o '
                  'Evangelho do dia na aba Hoje). O que o texto diz em si mesmo?\n'
                  '2) Meditatio (Meditação): repita a frase que mais tocou seu '
                  'coração. O que Deus está me dizendo hoje?\n'
                  '3) Oratio (Oração): responda a Deus com suas palavras — '
                  'louvor, pedido de perdão ou súplica.\n'
                  '4) Contemplatio (Contemplação): permaneça alguns minutos em '
                  'silêncio sereno diante do Senhor, deixando a Palavra agir.',
            ),
            StudyLessonSection(
              heading: 'Dica prática no site',
              body:
                  'Experimente ativar o som ambiente bem baixo (Chuva ou '
                  'Meditação no canto inferior direito), abrir o Evangelho do '
                  'dia e ouvir a leitura uma vez antes de meditar em silêncio.',
            ),
          ],
          churchTeaching:
              'A Igreja recomenda insistentemente a Lectio Divina a todos os '
              'fiéis, recordando com Santo Ambrósio que "falamos com Deus '
              'quando rezamos; ouvimo-Lo quando lemos as divinas palavras".',
          cicReference: 'CIC § 2705–2708',
          quiz: [
            StudyQuizQuestion(
              question: 'Na Lectio Divina, qual é a ordem tradicional dos quatro passos?',
              options: [
                'Debate, resumo, memorização e prova',
                'Leitura, Meditação, Oração e Contemplação',
                'Contemplação, Leitura, Estudo histórico e Silêncio',
              ],
              correctIndex: 1,
              explanation:
                  'Lectio (ler), Meditatio (meditar), Oratio (rezar) e '
                  'Contemplatio (repousar em Deus) formam a escada clássica da '
                  'leitura orante.',
            ),
          ],
          prayer:
              'Fala, Senhor, que o teu servo escuta. Que tua Palavra encontre '
              'em mim terra boa e dê frutos de caridade. Amém.',
        ),
      ],
    ),
    StudyTrack(
      id: 'quatro-pilares-da-fe',
      title: 'Os 4 Pilares da Fé Católica',
      subtitle:
          'Um mapa claro do Catecismo da Igreja Católica: Credo, Sacramentos, '
          'Mandamentos e Oração cristã.',
      level: StudyLevel.essential,
      estimatedMinutes: 25,
      lessons: [
        StudyLesson(
          id: 'pilares-1-credo',
          number: 1,
          title: '1º Pilar: O Credo — Em quem cremos',
          durationMinutes: 6,
          summary:
              'A fé cristã não é uma lista de ideias abstratas, mas adesão '
              'pessoal ao Deus Uno e Trino que se revelou em Jesus Cristo.',
          anchorReference: 'Jo 3,16',
          anchorQuote:
              '«Com efeito, de tal modo Deus amou o mundo, que lhe deu seu Filho '
              'único, para que todo o que nele crer não pereça, mas tenha a vida eterna.»',
          additionalReferences: ['Mt 28,19', 'Rm 10,9-10', 'Hb 11,1'],
          sections: [
            StudyLessonSection(
              heading: 'A estrutura trinitária do Credo',
              body:
                  'Tanto o Símbolo dos Apóstolos quanto o Credo Niceno-Constantinopolitano '
                  'estão organizados em três grandes capítulos: Deus Pai e a obra '
                  'da Criação; Jesus Cristo, verdadeiro Deus e verdadeiro homem, '
                  'e a obra da Redenção; o Espírito Santo, a Igreja, o perdão dos '
                  'pecados e a vida eterna.',
            ),
            StudyLessonSection(
              heading: 'Crer é um ato de confiança e inteligência',
              body:
                  'A fé não se opõe à razão: ela a ilumina. Ao dizer "Creio", '
                  'acolhemos livremente o testemunho de Deus que não pode '
                  'enganar-se nem enganar-nos, unidos à fé de toda a Igreja.',
            ),
          ],
          churchTeaching:
              'A primeira parte do Catecismo da Igreja Católica (§ 26–1065) '
              'explica artigo por artigo a profissão de fé batismal.',
          cicReference: 'CIC § 185–197',
          quiz: [
            StudyQuizQuestion(
              question: 'Em torno de qual mistério central está estruturado o Credo?',
              options: [
                'A Santíssima Trindade: Pai, Filho e Espírito Santo',
                'Apenas a história dos reis de Israel',
                'Os sete dias da semana litúrgica',
              ],
              correctIndex: 0,
              explanation:
                  'O Credo professa nossa fé no Pai Criador, no Filho Redentor '
                  'e no Espírito Santo Santificador.',
            ),
          ],
          prayer:
              'Senhor, eu creio, mas aumenta a minha fé. Ajuda-me a professar '
              'com os lábios e com a vida o amor da Santíssima Trindade. Amém.',
        ),
        StudyLesson(
          id: 'pilares-2-sacramentos',
          number: 2,
          title: '2º Pilar: Os Sete Sacramentos',
          durationMinutes: 7,
          summary:
              'Conheça os sinais visíveis instituídos por Cristo que comunicam '
              'realmente a graça divina em cada etapa da vida cristã.',
          anchorReference: 'Jo 6,51',
          anchorQuote:
              '«Eu sou o pão vivo que desceu do céu. Quem comer deste pão '
              'viverá eternamente.»',
          additionalReferences: ['Mt 28,19-20', 'Jo 20,22-23', 'Tg 5,14-15'],
          sections: [
            StudyLessonSection(
              heading: 'Três grupos que acompanham toda a vida',
              body:
                  '• Iniciação Cristã: Batismo (nascimento para a vida nova), '
                  'Crisma (efusão do Espírito Santo) e Eucaristia (alimento e '
                  'centro da vida cristã).\n'
                  '• Cura: Penitência/Confissão (perdão e reconciliação) e '
                  'Unção dos Enfermos (conforto e graça na doença).\n'
                  '• Serviço da Comunhão: Ordem (ministério sacerdotal) e '
                  'Matrimônio (aliança de amor e família cristã).',
            ),
            StudyLessonSection(
              heading: 'Sinais eficazes, não meros símbolos',
              body:
                  'No sacramento, é o próprio Cristo quem age através da Igreja. '
                  'Água, pão, vinho, óleo e palavras humanas tornam-se canais '
                  'reais da graça quando celebrados na fé da Igreja.',
            ),
          ],
          churchTeaching:
              'Os sacramentos "são forças que saem do Corpo de Cristo, sempre '
              'vivo e vivificante, e ações do Espírito Santo em seu Corpo que é '
              'a Igreja" (CIC § 1116).',
          cicReference: 'CIC § 1113–1134',
          quiz: [
            StudyQuizQuestion(
              question: 'Quais são os três sacramentos da Iniciação Cristã?',
              options: [
                'Batismo, Confissão e Matrimônio',
                'Batismo, Crisma e Eucaristia',
                'Eucaristia, Ordem e Unção dos Enfermos',
              ],
              correctIndex: 1,
              explanation:
                  'Pelo Batismo, Crisma e Eucaristia lançam-se os fundamentos '
                  'de toda a vida cristã (CIC § 1212).',
            ),
          ],
          prayer:
              'Jesus, fonte de toda graça, faz-me amar e frequentar os '
              'sacramentos com fé viva, especialmente a Eucaristia e a Confissão. Amém.',
        ),
        StudyLesson(
          id: 'pilares-3-vida-em-cristo',
          number: 3,
          title: '3º Pilar: A Vida em Cristo — Bem-aventuranças e Mandamentos',
          durationMinutes: 6,
          summary:
              'A moral católica não é um peso de proibições, mas o caminho da '
              'liberdade verdadeira e da felicidade segundo o coração de Deus.',
          anchorReference: 'Mt 5,3-8',
          anchorQuote:
              '«Bem-aventurados os pobres em espírito, porque deles é o Reino '
              'dos Céus... Bem-aventurados os puros de coração, porque verão a Deus.»',
          additionalReferences: ['Mt 22,37-40', 'Ex 20,1-17', '1Cor 13,4-7'],
          sections: [
            StudyLessonSection(
              heading: 'Primeiro o dom da graça, depois a resposta do amor',
              body:
                  'No Êxodo, Deus primeiro liberta o povo do Egito e só depois '
                  'entrega os Dez Mandamentos. Da mesma forma, no Evangelho, '
                  'Jesus primeiro nos ama e nos chama filhos; os mandamentos '
                  'protegem essa liberdade contra a escravidão do pecado.',
            ),
            StudyLessonSection(
              heading: 'Virtudes que moldam o coração',
              body:
                  'Pela graça recebemos as virtudes teologais (Fé, Esperança e '
                  'Caridade) e exercitamos as virtudes cardeais (Prudência, '
                  'Justiça, Fortaleza e Temperança), resumidas no duplo mandamento '
                  'do amor a Deus e ao próximo.',
            ),
          ],
          churchTeaching:
              'As Bem-aventuranças desenham o rosto de Jesus Cristo e respondem '
              'ao desejo natural de felicidade que Deus colocou no coração humano.',
          cicReference: 'CIC § 1716–1724',
          quiz: [
            StudyQuizQuestion(
              question: 'Quais são as três virtudes teologais?',
              options: [
                'Prudência, Justiça e Fortaleza',
                'Fé, Esperança e Caridade',
                'Pobreza, Castidade e Obediência',
              ],
              correctIndex: 1,
              explanation:
                  'Fé, Esperança e Caridade são infundidas por Deus na alma para '
                  'nos unir diretamente a Ele (CIC § 1813).',
            ),
          ],
          prayer:
              'Senhor, escreve tua lei de amor em meu coração para que minhas '
              'escolhas diárias reflitam o teu Evangelho. Amém.',
        ),
        StudyLesson(
          id: 'pilares-4-oracao',
          number: 4,
          title: '4º Pilar: A Oração Cristã e o Pai-Nosso',
          durationMinutes: 6,
          summary:
              'Entenda o que é rezar, as formas de oração e por que o Pai-Nosso '
              'é o resumo de todo o Evangelho.',
          anchorReference: 'Mt 6,9-13',
          anchorQuote:
              '«Vós, portanto, orai assim: Pai nosso que estás nos céus, '
              'santificado seja o teu nome...»',
          additionalReferences: ['Lc 11,1-4', 'Fl 4,6-7', 'Rm 8,26'],
          sections: [
            StudyLessonSection(
              heading: 'Oração é relação filial',
              body:
                  'Santa Teresa de Ávila definia a oração como "tratar de amizade '
                  'com Quem sabemos que nos ama". Ela se expressa em cinco '
                  'movimentos: bênção/adoração, petição, intercessão, ação de '
                  'graças e louvor.',
            ),
            StudyLessonSection(
              heading: 'As sete petições do Pai-Nosso',
              body:
                  'As três primeiras petições olham para a glória do Pai (seu '
                  'Nome, seu Reino, sua Vontade). As quatro últimas apresentam '
                  'nossas necessidades diante dEle (o pão de cada dia, o perdão, '
                  'a proteção na tentação e a libertação do mal).',
            ),
          ],
          churchTeaching:
              'Tertuliano chamava o Pai-Nosso de "o resumo de todo o Evangelho". '
              'A Igreja o reza diariamente na Missa e na Liturgia das Horas.',
          cicReference: 'CIC § 2759–2776',
          quiz: [
            StudyQuizQuestion(
              question: 'Quantas petições compõem a oração do Pai-Nosso?',
              options: ['Três petições', 'Cinco petições', 'Sete petições'],
              correctIndex: 2,
              explanation:
                  'São sete petições: três voltadas para a glória de Deus e '
                  'quatro voltadas para as nossas necessidades (CIC § 2803).',
            ),
          ],
          prayer:
              'Senhor, ensina-nos a rezar com perseverança, humildade e '
              'confiança de filhos no colo do Pai. Amém.',
        ),
      ],
    ),
    StudyTrack(
      id: 'escritura-e-primeiros-cristaos',
      title: 'Escritura e Primeiros Cristãos',
      subtitle:
          'Veja como os grandes temas da fé católica — Eucaristia, Maria, '
          'Pedro e Confissão — brotam da Bíblia e dos Padres da Igreja.',
      level: StudyLevel.intermediate,
      estimatedMinutes: 26,
      lessons: [
        StudyLesson(
          id: 'temas-1-eucaristia',
          number: 1,
          title: 'A Eucaristia na Bíblia e nos Padres da Igreja',
          durationMinutes: 7,
          summary:
              'Do maná no deserto ao discurso do Pão da Vida e à Última Ceia: '
              'a fé na presença real de Cristo desde os primeiros séculos.',
          anchorReference: 'Jo 6,53-56',
          anchorQuote:
              '«A minha carne é verdadeiramente uma comida e o meu sangue é '
              'verdadeiramente uma bebida. Quem come a minha carne e bebe o meu '
              'sangue permanece em mim e eu nele.»',
          additionalReferences: ['1Cor 11,23-26', 'Lc 22,19-20', 'Ex 16,4'],
          sections: [
            StudyLessonSection(
              heading: 'Jesus não suavizou suas palavras em Cafarnaum',
              body:
                  'Em João 6, quando muitos discípulos se escandalizaram achando '
                  'dura a fala de comer sua carne, Jesus não corrigiu dizendo '
                  '"era apenas um símbolo". Ao contrário, reafirmou com ainda '
                  'mais força a realidade do dom de seu Corpo e Sangue, cumprida '
                  'na Última Ceia: "Isto é o meu Corpo".',
            ),
            StudyLessonSection(
              heading: 'O testemunho dos primeiros séculos',
              body:
                  'Já por volta do ano 107 d.C., Santo Inácio de Antioquia '
                  '(discípulo de São João) afirmava que a Eucaristia é "a carne '
                  'de nosso Salvador Jesus Cristo". E São Justino Mártir (~155) '
                  'descreveu a Missa dominical explicando que o pão e o vinho '
                  'consagrados não são alimento comum, mas a Carne e o Sangue de Jesus.',
            ),
          ],
          churchTeaching:
              'A Eucaristia é "fonte e cume de toda a vida cristã", pois nela '
              'está contido todo o bem espiritual da Igreja, ou seja, o próprio '
              'Cristo, nossa Páscoa.',
          cicReference: 'CIC § 1322–1344',
          quiz: [
            StudyQuizQuestion(
              question: 'Qual Padre Apostólico (~107 d.C.) escreveu que a Eucaristia é "a carne de nosso Salvador Jesus Cristo"?',
              options: [
                'Santo Inácio de Antioquia',
                'São Tomás de Aquino',
                'São Francisco de Assis',
              ],
              correctIndex: 0,
              explanation:
                  'Santo Inácio de Antioquia, bispo e mártir do início do '
                  'século II, testemunha a fé apostólica na presença real.',
            ),
          ],
          prayer:
              'Jesus presente no Santíssimo Sacramento, aumenta minha reverência '
              'e fome de Ti na Santa Missa. Amém.',
        ),
        StudyLesson(
          id: 'temas-2-maria',
          number: 2,
          title: 'Maria na História da Salvação',
          durationMinutes: 6,
          summary:
              'Compreenda o papel bíblico de Nossa Senhora como a Nova Eva, '
              'a Arca da Nova Aliança e Mãe dos discípulos.',
          anchorReference: 'Lc 1,28-38',
          anchorQuote:
              '«Alegra-te, cheia de graça, o Senhor está contigo... Eis aqui a '
              'serva do Senhor; faça-se em mim segundo a tua palavra.»',
          additionalReferences: ['Lc 1,42-48', 'Jo 2,1-11', 'Jo 19,25-27'],
          sections: [
            StudyLessonSection(
              heading: 'A Nova Eva e a Arca da Nova Aliança',
              body:
                  'Assim como a desobediência de Eva trouxe morte, o "sim" fiel '
                  'de Maria abriu caminho à salvação (Santo Ireneu, séc. II). '
                  'Em Lucas 1, os paralelos com 2Sm 6 mostram Maria como a nova '
                  'Arca que carrega não tábuas de pedra, mas o próprio Deus feito '
                  'carne.',
            ),
            StudyLessonSection(
              heading: 'Maria sempre aponta para Cristo',
              body:
                  'Em Caná da Galileia, suas últimas palavras registradas nos '
                  'Evangelhos são o programa de toda devoção mariana: "Fazei tudo '
                  'o que Ele vos disser" (Jo 2,5). Honrar a Mãe nunca diminui a '
                  'glória do Filho; antes, nos leva diretamente a Ele.',
            ),
          ],
          churchTeaching:
              'A Igreja distingue claramente a adoração (latria), devida somente '
              'a Deus, da veneração especial (hiperdulia) prestada a Maria, '
              'Mãe de Deus.',
          cicReference: 'CIC § 484–511',
          quiz: [
            StudyQuizQuestion(
              question: 'Qual foi o conselho de Maria aos serventes nas bodas de Caná (Jo 2,5)?',
              options: [
                '"Fazei tudo o que Ele vos disser"',
                '"Esperai até o próximo sábado"',
                '"Voltai para Jerusalém"',
              ],
              correctIndex: 0,
              explanation:
                  'Maria intercede junto a Jesus e orienta sempre os discípulos '
                  'à obediência a seu Filho.',
            ),
          ],
          prayer:
              'Santa Maria, Mãe de Deus, ensina-nos a dizer "sim" à vontade do '
              'Pai e a fazer tudo o que Jesus nos disser. Amém.',
        ),
        StudyLesson(
          id: 'temas-3-pedro-igreja',
          number: 3,
          title: 'Pedro, as Chaves e a Unidade da Igreja',
          durationMinutes: 6,
          summary:
              'O significado bíblico da mudança de nome para Cefas (Rocha), das '
              'chaves do Reino e da missão de confirmar os irmãos na fé.',
          anchorReference: 'Mt 16,18-19',
          anchorQuote:
              '«Tu és Pedro, e sobre esta pedra edificarei a minha Igreja, e as '
              'portas do inferno não prevalecerão contra ela. Eu te darei as '
              'chaves do Reino dos Céus.»',
          additionalReferences: ['Is 22,22', 'Lc 22,31-32', 'Jo 21,15-17'],
          sections: [
            StudyLessonSection(
              heading: 'As chaves no Antigo Testamento',
              body:
                  'Em Isaías 22,22, receber a "chave da casa de Davi" significa '
                  'ser constituído mordomo-mor do Rei, com autoridade para abrir '
                  'e fechar em nome dele. Jesus usa exatamente essa imagem real ao '
                  'entregar as chaves do Reino a Simão Pedro.',
            ),
            StudyLessonSection(
              heading: 'Um serviço de unidade para todos os tempos',
              body:
                  'Após a Ressurreição, Jesus confirma Pedro como pastor: '
                  '"Apascenta as minhas ovelhas" (Jo 21,17). Essa missão continua '
                  'nos sucessores de Pedro, os Bispos de Roma (os Papas — veja a '
                  'aba Papas do site), como sinal visível da unidade da Igreja.',
            ),
          ],
          churchTeaching:
              'O Papa, Bispo de Roma e sucessor de São Pedro, é "o perpétuo e '
              'visível princípio e fundamento da unidade" dos bispos e de todos '
              'os fiéis.',
          cicReference: 'CIC § 880–886',
          quiz: [
            StudyQuizQuestion(
              question: 'Qual passagem do Antigo Testamento ilumina a entrega das chaves do Reino a Pedro?',
              options: [
                'Isaías 22,22 (o mordomo da casa de Davi)',
                'Gênesis 11 (a Torre de Babel)',
                'Jonas 1 (a tempestade no mar)',
              ],
              correctIndex: 0,
              explanation:
                  'Em Isaías 22,22, o rei entrega a chave do palácio ao seu '
                  'mordomo, que governa com autoridade delegada em nome do rei.',
            ),
          ],
          prayer:
              'Senhor Jesus, Bom Pastor, fortalece o Santo Padre e conserva a '
              'tua Igreja unida na verdade e na caridade. Amém.',
        ),
        StudyLesson(
          id: 'temas-4-confissao',
          number: 4,
          title: 'O Perdão dos Pecados e a Confissão',
          durationMinutes: 7,
          summary:
              'Por que Jesus confiou aos Apóstolos o poder de perdoar pecados e '
              'como a Confissão é um encontro de misericórdia e cura.',
          anchorReference: 'Jo 20,21-23',
          anchorQuote:
              '«Recebei o Espírito Santo. Àqueles a quem perdoardes os pecados, '
              'ser-lhes-ão perdoados; àqueles a quem os retiverdes, ser-lhes-ão retidos.»',
          additionalReferences: ['2Cor 5,18-20', 'Tg 5,16', 'Lc 15,11-24'],
          sections: [
            StudyLessonSection(
              heading: 'O primeiro presente do Ressuscitado',
              body:
                  'Na própria noite da Páscoa, Jesus sopra o Espírito Santo sobre '
                  'os Apóstolos e lhes confia o ministério da reconciliação. Para '
                  'exercer o discernimento de perdoar ou reter em nome de Cristo, '
                  'é preciso que o penitente manifeste seus pecados.',
            ),
            StudyLessonSection(
              heading: 'Quem perdoa é sempre Deus, por meio do sacerdote',
              body:
                  'O padre não perdoa por poder próprio, mas "in persona Christi" '
                  '(na pessoa de Cristo). Ouvir com os próprios ouvidos "Eu te '
                  'absolvo dos teus pecados" traz paz concreta à consciência e '
                  'restaura a comunhão com Deus e com a Igreja.',
            ),
          ],
          churchTeaching:
              'A Confissão sacramental é um tribunal de misericórdia, não de '
              'condenação: nela o Pai abraça o filho pródigo que volta para casa.',
          cicReference: 'CIC § 1422–1445',
          quiz: [
            StudyQuizQuestion(
              question: 'Em qual passagem Jesus confia aos Apóstolos o poder de perdoar os pecados?',
              options: ['João 20,21-23', 'Mateus 2,1-12', 'Lucas 2,1-7'],
              correctIndex: 0,
              explanation:
                  'Na noite da Ressurreição (Jo 20,21-23), Jesus sopra o '
                  'Espírito Santo e institui o sacramento da Reconciliação.',
            ),
          ],
          prayer:
              'Pai de misericórdia, dá-me um coração contrito e humilde para '
              'buscar sempre o teu perdão e recomeçar com alegria. Amém.',
        ),
      ],
    ),
  ];

  static const List<StudyGlossaryEntry> glossary = [
    StudyGlossaryEntry(
      id: 'alianca',
      term: 'Aliança',
      category: GlossaryCategory.scripture,
      definition:
          'Pacto sagrado de comunhão familiar estabelecido por Deus com a '
          'humanidade (Noé, Abraão, Moisés, Davi) e levado à plenitude na '
          'Nova e Eterna Aliança no Sangue de Cristo.',
      bibleReference: 'Lc 22,20',
    ),
    StudyGlossaryEntry(
      id: 'canon',
      term: 'Cânon Bíblico',
      category: GlossaryCategory.scripture,
      definition:
          'Do grego kanon ("regra", "medida"): lista oficial dos 73 livros '
          'reconhecidos pela Igreja como inspirados por Deus (46 do Antigo '
          'Testamento e 27 do Novo Testamento).',
    ),
    StudyGlossaryEntry(
      id: 'deuterocanonicos',
      term: 'Livros Deuterocanônicos',
      category: GlossaryCategory.scripture,
      definition:
          'Os sete livros do Antigo Testamento presentes na Bíblia grega '
          '(Septuaginta) usada pelos Apóstolos e acolhidos no cânon católico: '
          'Tobias, Judite, 1 e 2 Macabeus, Sabedoria, Eclesiástico e Baruc '
          '(além de partes de Ester e Daniel).',
    ),
    StudyGlossaryEntry(
      id: 'tipologia',
      term: 'Tipologia (Sentido Tipológico)',
      category: GlossaryCategory.scripture,
      definition:
          'Leitura que reconhece como pessoas, fatos e instituições do Antigo '
          'Testamento ("tipos") prefiguram Cristo e os sacramentos no Novo '
          'Testamento (ex.: a Arca de Noé prefigura o Batismo).',
      bibleReference: '1Pd 3,20-21',
    ),
    StudyGlossaryEntry(
      id: 'parabola',
      term: 'Parábola',
      category: GlossaryCategory.scripture,
      definition:
          'Narrativa breve retirada da vida cotidiana usada por Jesus para '
          'revelar os mistérios do Reino de Deus e provocar uma decisão de '
          'conversão no ouvinte.',
      bibleReference: 'Mt 13,3-9',
    ),
    StudyGlossaryEntry(
      id: 'tradicao',
      term: 'Sagrada Tradição',
      category: GlossaryCategory.doctrine,
      definition:
          'Transmissão viva da Palavra de Deus confiada por Cristo aos '
          'Apóstolos e continuada na Igreja sob a assistência do Espírito Santo, '
          'em harmonia inseparável com a Sagrada Escritura.',
      bibleReference: '2Ts 2,15',
    ),
    StudyGlossaryEntry(
      id: 'magisterio',
      term: 'Magistério da Igreja',
      category: GlossaryCategory.doctrine,
      definition:
          'Ofício de ensinar e interpretar autenticamente a Palavra de Deus '
          'escrita ou transmitida, confiado ao Papa e aos Bispos em comunhão '
          'com ele.',
      exampleOrNote: 'Não cria revelação nova; guarda fielmente o depósito da fé.',
    ),
    StudyGlossaryEntry(
      id: 'graca',
      term: 'Graça Santificante',
      category: GlossaryCategory.doctrine,
      definition:
          'Dom gratuito e sobrenatural pelo qual Deus nos faz participantes '
          'de sua própria vida divina, tornando-nos seus filhos adotivos.',
      bibleReference: 'Ef 2,8',
    ),
    StudyGlossaryEntry(
      id: 'sacramento',
      term: 'Sacramento',
      category: GlossaryCategory.liturgy,
      definition:
          'Sinal sensível e eficaz da graça, instituído por Cristo e confiado '
          'à Igreja, pelo qual nos é dispensada a vida divina.',
      exampleOrNote:
          'São sete: Batismo, Crisma, Eucaristia, Confissão, Unção dos Enfermos, Ordem e Matrimônio.',
    ),
    StudyGlossaryEntry(
      id: 'transubstanciacao',
      term: 'Transubstanciação',
      category: GlossaryCategory.liturgy,
      definition:
          'Conversão de toda a substância do pão na substância do Corpo de '
          'Cristo e de toda a substância do vinho na substância de seu Sangue '
          'durante a consagração na Santa Missa, permanecendo as aparências '
          '(espécies) de pão e vinho.',
      bibleReference: '1Cor 11,23-25',
    ),
    StudyGlossaryEntry(
      id: 'epiclese',
      term: 'Epiclese',
      category: GlossaryCategory.liturgy,
      definition:
          'Invocação solene do Espírito Santo feita pelo sacerdote na Missa '
          'sobre o pão e o vinho para que se tornem o Corpo e o Sangue de Cristo.',
    ),
    StudyGlossaryEntry(
      id: 'ano-liturgico',
      term: 'Ano Litúrgico',
      category: GlossaryCategory.liturgy,
      definition:
          'Ciclo anual em que a Igreja celebra todo o mistério de Cristo: '
          'Advento, Natal, Quaresma, Tríduo Pascal, Páscoa e Tempo Comum.',
    ),
    StudyGlossaryEntry(
      id: 'lectio-divina',
      term: 'Lectio Divina',
      category: GlossaryCategory.spirituality,
      definition:
          'Leitura orante da Sagrada Escritura em quatro passos — Leitura, '
          'Meditação, Oração e Contemplação — buscando ouvir Deus pessoalmente.',
    ),
    StudyGlossaryEntry(
      id: 'latria-dulia',
      term: 'Latria, Hiperdulia e Dulia',
      category: GlossaryCategory.doctrine,
      definition:
          'Termos da teologia católica que distinguem a adoração devida '
          'exclusivamente a Deus (latria) da veneração especial a Nossa Senhora '
          '(hiperdulia) e da honra aos santos (dulia).',
    ),
    StudyGlossaryEntry(
      id: 'patristica',
      term: 'Patrística',
      category: GlossaryCategory.doctrine,
      definition:
          'Estudo da vida, dos escritos e da doutrina dos Padres da Igreja '
          '(séculos I a VIII), testemunhas privilegiadas da fé apostólica.',
    ),
    StudyGlossaryEntry(
      id: 'exame-consciencia',
      term: 'Exame de Consciência',
      category: GlossaryCategory.spirituality,
      definition:
          'Revisão orante do dia ou da vida à luz da Palavra de Deus e dos '
          'Mandamentos, agradecendo os dons recebidos e reconhecendo os pecados '
          'com desejo de conversão.',
    ),
  ];

  static const List<StudyFaqItem> faqs = [
    StudyFaqItem(
      id: 'faq-73-livros',
      question: 'Por que a Bíblia católica tem 73 livros e a protestante 66?',
      shortAnswer:
          'Porque a Igreja preservou o cânon completo do Antigo Testamento usado '
          'pelos Apóstolos (a Septuaginta), definido oficialmente no século IV.',
      explanation:
          'No tempo de Jesus, a tradução grega das Escrituras (Septuaginta) era '
          'a mais citada pelos autores do Novo Testamento e continha os sete '
          'livros deuterocanônicos (Sabedoria, Eclesiástico, Tobias, Judite, '
          'Baruc, 1 e 2 Macabeus). Os concílios de Hipona (393) e Cartago (397) '
          'confirmaram esses 73 livros, usados por toda a cristandade até o '
          'século XVI, quando a Reforma os retirou do cânon.',
      bibleReferences: ['2Tm 3,16-17', 'Hb 11,35'],
      cicReference: 'CIC § 120',
    ),
    StudyFaqItem(
      id: 'faq-imagens',
      question: 'Católicos adoram imagens ou estátuas?',
      shortAnswer:
          'Não. A adoração (latria) pertence somente a Deus; as imagens são '
          'sinais de memória e veneração, como fotografias de pessoas amadas.',
      explanation:
          'O Primeiro Mandamento proíbe a idolatria — tomar uma criatura ou '
          'objeto como se fosse Deus. Ao mesmo tempo, na própria Bíblia Deus '
          'mandou esculpir querubins na Arca da Aliança (Ex 25,18) e a serpente '
          'de bronze (Nm 21,8). A honra prestada a uma imagem sacra dirige-se '
          'sempre à pessoa representada (Cristo, Maria ou os santos), jamais ao '
          'gesso ou à madeira.',
      bibleReferences: ['Ex 25,18-20', 'Cl 1,15'],
      cicReference: 'CIC § 2129–2132',
    ),
    StudyFaqItem(
      id: 'faq-maria-santos',
      question: 'Por que pedir a intercessão de Maria e dos santos se Jesus é o único Mediador?',
      shortAnswer:
          'Porque pedir oração aos irmãos vivos no Céu não substitui Cristo — '
          'participa de sua única mediação, assim como pedimos oração uns aos outros na Terra.',
      explanation:
          'Em 1Tm 2,1-5, o mesmo São Paulo que proclama Cristo como "único '
          'mediador" pede imediatamente que façamos súplicas e intercessões uns '
          'pelos outros. Deus não é Deus de mortos, mas de vivos (Mc 12,27): os '
          'santos no Céu formam conosco um só Corpo em Cristo e apresentam '
          'nossas orações diante de Deus (Ap 5,8).',
      bibleReferences: ['1Tm 2,1-5', 'Tg 5,16', 'Ap 5,8'],
      cicReference: 'CIC § 956–957',
    ),
    StudyFaqItem(
      id: 'faq-confissao',
      question: 'Por que confessar os pecados ao padre e não apenas direto a Deus?',
      shortAnswer:
          'Porque o próprio Jesus quis oferecer o perdão através do ministério '
          'dos Apóstolos, dando-nos a certeza concreta da absolvição.',
      explanation:
          'Deus certamente ouve nossa oração de arrependimento a qualquer hora, '
          'mas foi Ele quem instituiu o sacramento da Reconciliação ao soprar o '
          'Espírito Santo sobre os Apóstolos: "Àqueles a quem perdoardes os '
          'pecados, ser-lhes-ão perdoados" (Jo 20,22-23). O padre age como '
          'instrumento de Cristo, sob sigilo absoluto.',
      bibleReferences: ['Jo 20,21-23', '2Cor 5,18-20', 'Tg 5,16'],
      cicReference: 'CIC § 1441–1445',
    ),
    StudyFaqItem(
      id: 'faq-batismo-criancas',
      question: 'Por que a Igreja batiza crianças pequenas?',
      shortAnswer:
          'Porque o Batismo é um dom gratuito da graça de Deus (como a '
          'circuncisão na Antiga Aliança), não um prêmio por merecimento próprio.',
      explanation:
          'No Novo Testamento, os Apóstolos batizam "casas inteiras" (At 16,15; '
          '16,33; 1Cor 1,16), sem excluir crianças. Jesus mesmo disse: "Deixai '
          'vir a mim as criancinhas" (Mc 10,14). Os pais e padrinhos professam '
          'a fé em nome da criança e assumem o compromisso de educá-la na vida '
          'cristã.',
      bibleReferences: ['Mc 10,13-16', 'At 16,31-33', 'Cl 2,11-12'],
      cicReference: 'CIC § 1250–1252',
    ),
    StudyFaqItem(
      id: 'faq-purgatorio',
      question: 'O que é o Purgatório e onde aparece na Bíblia?',
      shortAnswer:
          'É a purificação final dos que morrem na graça de Deus, mas ainda '
          'precisam ser purificados de imperfeições antes de entrar no Céu.',
      explanation:
          'Nada de impuro pode entrar na presença de Deus (Ap 21,27). Em '
          '2Mc 12,43-46 já se reza pelos falecidos, e São Paulo fala de uma '
          'salvação "como através do fogo" que purifica as obras (1Cor 3,13-15). '
          'O Purgatório não é uma segunda chance para quem rejeitou Deus, mas '
          'um ato de misericórdia para quem já está salvo.',
      bibleReferences: ['1Cor 3,13-15', 'Mt 12,32', 'Ap 21,27'],
      cicReference: 'CIC § 1030–1032',
    ),
    StudyFaqItem(
      id: 'faq-missa-sacrificio',
      question: 'A Missa "sacrifica Jesus de novo"?',
      shortAnswer:
          'Não. Cristo morreu uma única vez na Cruz; a Missa torna presente '
          '(atualiza) hoje aquele mesmo e único sacrifício redentor.',
      explanation:
          'A Carta aos Hebreus afirma claramente que o sacrifício de Cristo é '
          'único e irrepetível (Hb 9,26-28). Na Santa Missa não há uma nova '
          'crucificação: no sentido bíblico de "memorial" (Lc 22,19 — "Fazei '
          'isto em memória de mim"), o próprio sacrifício do Calvário torna-se '
          'presente de modo incruento para aplicar seus frutos à nossa vida.',
      bibleReferences: ['Lc 22,19-20', '1Cor 11,23-26', 'Hb 9,26-28'],
      cicReference: 'CIC § 1362–1368',
    ),
    StudyFaqItem(
      id: 'faq-sola-scriptura',
      question: 'A Bíblia ensina "Sola Scriptura" (só a Bíblia)?',
      shortAnswer:
          'Não. A própria Bíblia manda guardar tanto os ensinamentos escritos '
          'quanto a tradição oral transmitida pelos Apóstolos e chama a Igreja '
          'de "coluna e sustentáculo da verdade".',
      explanation:
          'São Paulo escreve aos Tessalonicenses: "Guardai as tradições que '
          'aprendestes, seja por nossa palavra, seja por nossa carta" (2Ts 2,15). '
          'A Bíblia é plenamente inspirada e indispensável, mas foi escrita '
          'dentro da Igreja e deve ser lida em comunhão com a Tradição viva e '
          'o Magistério.',
      bibleReferences: ['2Ts 2,15', '1Tm 3,15', '2Pd 1,20'],
      cicReference: 'CIC § 80–82',
    ),
  ];
}
