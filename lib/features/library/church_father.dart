import '../../data/sources/search_text.dart';

enum PatristicGroup {
  apostolic('Padres Apostólicos'),
  greek('Patrística Grega e Oriental'),
  latin('Patrística Latina e Ocidental');

  const PatristicGroup(this.label);

  final String label;
}

/// Representa um Padre ou Patriarca da Igreja no catálogo patrístico.
class ChurchFather {
  ChurchFather({
    required this.id,
    required this.order,
    required this.name,
    required this.title,
    required this.period,
    required this.origin,
    required this.group,
    required this.summary,
    required this.biography,
    required this.keyWorks,
    required this.imageAsset,
    this.quote = '',
  });

  final String id;
  final int order;
  final String name;
  final String title;
  final String period;
  final String origin;
  final PatristicGroup group;
  final String summary;
  final List<String> biography;
  final List<String> keyWorks;
  final String imageAsset;
  final String quote;

  late final String _searchIndex = normalizeForSearch(
    '$name $title $period $origin ${group.label} $summary ${keyWorks.join(' ')}',
  );

  bool matches(String normalizedQuery) => _searchIndex.contains(normalizedQuery);
}

/// Catálogo dos principais Padres Apostólicos, Apologistas e Patriarcas
/// dos primeiros oito séculos do cristianismo.
class PatristicsCatalog {
  const PatristicsCatalog._();

  static final List<ChurchFather> fathers = List.unmodifiable([
    ChurchFather(
      id: 'clemente-roma',
      order: 1,
      name: 'São Clemente de Roma',
      title: 'Bispo de Roma · Padre Apostólico',
      period: 'Século I · † c. 99',
      origin: 'Roma',
      group: PatristicGroup.apostolic,
      summary:
          'Terceiro sucessor de São Pedro, escreveu a carta à Igreja de Corinto em defesa da concórdia e da sucessão apostólica.',
      biography: const [
        'Clemente pastoreou a comunidade cristã de Roma no final do século I, sendo contado pelas listas antigas como o terceiro bispo de Roma após São Pedro.',
        'Sua Primeira Epístola aos Coríntios, escrita por volta do ano 96 para restaurar a paz diante de divisões internas, é um dos documentos mais antigos do cristianismo fora do Novo Testamento e testemunha o princípio da sucessão apostólica.',
      ],
      keyWorks: const ['Primeira Epístola aos Coríntios'],
      quote:
          'Olhemos com atenção para o Pai e Criador do universo e mantenhamos firme a união com os seus dons de paz.',
      imageAsset: 'assets/papas/retratos/4.png',
    ),
    ChurchFather(
      id: 'inacio-antioquia',
      order: 2,
      name: 'Santo Inácio de Antioquia',
      title: 'Patriarca de Antioquia · Mártir e Padre Apostólico',
      period: 'c. 35–107',
      origin: 'Antioquia da Síria',
      group: PatristicGroup.apostolic,
      summary:
          'Discípulo da geração apostólica que escreveu sete cartas a caminho do martírio em Roma e cunhou o termo "Igreja Católica".',
      biography: const [
        'Bispo de Antioquia — onde os discípulos foram chamados cristãos pela primeira vez —, Inácio foi preso durante a perseguição de Trajano e escoltado por soldados até Roma.',
        'Durante a viagem redigiu sete cartas célebres às igrejas da Ásia e de Roma, exortando à unidade em torno do bispo, do presbitério e dos diáconos, celebrando a Eucaristia como "remédio de imortalidade" e usando pela primeira vez a expressão "Igreja Católica".',
      ],
      keyWorks: const [
        'Carta aos Efésios',
        'Carta aos Romanos',
        'Carta aos Esmirnenses',
      ],
      quote:
          'Sou trigo de Deus; que eu seja moído pelos dentes das feras para me tornar pão puro de Cristo.',
      imageAsset: 'assets/patristica/inacio_antioquia.jpg',
    ),
    ChurchFather(
      id: 'policarpo-esmirna',
      order: 3,
      name: 'São Policarpo de Esmirna',
      title: 'Bispo de Esmirna · Mártir e Padre Apostólico',
      period: 'c. 69–155',
      origin: 'Esmirna (atual Izmir, Turquia)',
      group: PatristicGroup.apostolic,
      summary:
          'Discípulo direto do apóstolo São João e mestre de Santo Ireneu, selou aos 86 anos uma vida inteira de fidelidade a Cristo.',
      biography: const [
        'Instruído pelos apóstolos na Ásia Menor e amigo de Santo Inácio de Antioquia, Policarpo tornou-se elo vivo entre a geração apostólica e os padres do século II.',
        'Preso na velhice e pressionado a renunciar à fé, recusou-se diante do procônsul romano, tornando o relato de seu "Martírio" o mais antigo testemunho desse gênero na Igreja.',
      ],
      keyWorks: const ['Carta aos Filipenses'],
      quote:
          'Oitenta e seis anos o tenho servido, e nenhum mal me fez; como poderia blasfemar contra o meu Rei que me salvou?',
      imageAsset: 'assets/patristica/policarpo.jpg',
    ),
    ChurchFather(
      id: 'justino-martir',
      order: 4,
      name: 'São Justino Mártir',
      title: 'Filósofo e Apologista · Mártir',
      period: 'c. 100–165',
      origin: 'Flávia Neápolis (Samaria)',
      group: PatristicGroup.greek,
      summary:
          'Primeiro grande filósofo cristão, defendeu a fé perante o império e descreveu em detalhes a missa dominical do século II.',
      biography: const [
        'Depois de percorrer as escolas filosóficas gregas em busca da verdade, Justino converteu-se ao cristianismo após conversar com um ancião à beira-mar que lhe mostrou os profetas e Cristo.',
        'Abriu uma escola cristã em Roma, apresentou duas Apologias aos imperadores defendendo a inocência moral dos cristãos e deixou a mais antiga descrição minuciosa do batismo e da celebração eucarística dominical.',
      ],
      keyWorks: const [
        'Primeira e Segunda Apologias',
        'Diálogo com Trifão',
      ],
      quote:
          'Tudo o que foi dito de verdadeiro por todos os pensadores pertence a nós, cristãos.',
      imageAsset: 'assets/patristica/justino.jpg',
    ),
    ChurchFather(
      id: 'ireneu-liao',
      order: 5,
      name: 'Santo Ireneu de Lião',
      title: 'Bispo de Lião · Doutor da Igreja',
      period: 'c. 130–202',
      origin: 'Esmirna (atuou na Gália, atual França)',
      group: PatristicGroup.greek,
      summary:
          'Discípulo de Policarpo que combateu o gnosticismo e afirmou a unidade entre o Antigo e o Novo Testamento.',
      biography: const [
        'Formado na tradição da Ásia Menor junto a São Policarpo, Ireneu tornou-se presbítero e depois bispo de Lugduno (Lião), na Gália, pastoreando uma comunidade que acabara de sofrer dura perseguição.',
        'Em sua obra "Contra as Heresias", defendeu que o mesmo Deus criador do Antigo Testamento é o Pai de Jesus Cristo, valorizando a Escritura lida na Igreja apostólica.',
      ],
      keyWorks: const [
        'Contra as Heresias (Adversus Haereses)',
        'Demonstração da Pregação Apostólica',
      ],
      quote: 'A glória de Deus é o ser humano vivo, e a vida do ser humano é a visão de Deus.',
      imageAsset: 'assets/patristica/ireneu.jpg',
    ),
    ChurchFather(
      id: 'tertuliano',
      order: 6,
      name: 'Tertuliano de Cartago',
      title: 'Apologista · Escritor Eclesiástico Latino',
      period: 'c. 155–220',
      origin: 'Cartago (Norte da África)',
      group: PatristicGroup.latin,
      summary:
          'Jurista convertido que moldou o vocabulário teológico em latim, introduzindo termos como "Trindade" e "Pessoa".',
      biography: const [
        'Jurista culto de Cartago, Tertuliano abraçou a fé cristã na maturidade e colocou sua retórica incisiva a serviço da defesa jurídica e moral dos cristãos no Império Romano.',
        'Apesar de na velhice ter aderido ao rigorismo montanista, suas formulações em latim sobre a Trindade e as duas naturezas de Cristo influenciaram profundamente toda a teologia ocidental.',
      ],
      keyWorks: const [
        'Apologético',
        'Da Prescrição dos Hereges',
        'Contra Práxeas',
      ],
      quote: 'O sangue dos mártires é semente de novos cristãos.',
      imageAsset: 'assets/patristica/tertuliano.png',
    ),
    ChurchFather(
      id: 'origenes',
      order: 7,
      name: 'Orígenes de Alexandria',
      title: 'Mestre Catequista e Exegeta',
      period: 'c. 185–253',
      origin: 'Alexandria (Egito)',
      group: PatristicGroup.greek,
      summary:
          'Pioneiro da exegese bíblica e da leitura espiritual das Escrituras, confessou a fé sob tortura na perseguição de Décio.',
      biography: const [
        'Filho do mártir Leônidas, Orígenes assumiu ainda jovem a escola catequética de Alexandria e mais tarde fundou um centro de estudos bíblicos em Cesareia da Palestina.',
        'Organizou a "Hexapla" comparando seis versões do Antigo Testamento e comentou quase toda a Bíblia. Preso e torturado durante a perseguição de Décio em 250, faleceu em consequência dos ferimentos.',
      ],
      keyWorks: const [
        'Hexapla',
        'Sobre os Princípios',
        'Contra Celso',
        'Tratado sobre a Oração',
      ],
      quote:
          'Ninguém pode compreender o sentido das Escrituras sem se reclinar sobre o peito de Jesus.',
      imageAsset: 'assets/patristica/origenes.jpg',
    ),
    ChurchFather(
      id: 'cipriano-cartago',
      order: 8,
      name: 'São Cipriano de Cartago',
      title: 'Bispo de Cartago · Mártir',
      period: 'c. 210–258',
      origin: 'Cartago (Norte da África)',
      group: PatristicGroup.latin,
      summary:
          'Retórico convertido que pastoreou Cartago durante pestes e perseguições, defendendo a unidade visível da Igreja.',
      biography: const [
        'Advogado e professor de retórica em Cartago, Cipriano distribuiu seus bens aos pobres após o batismo e foi eleito bispo poucos anos depois.',
        'Durante a peste de 252 organizou o socorro aos doentes sem distinção entre cristãos e pagãos; escreveu sobre a unidade da Igreja e morreu decapitado em 258 como testemunha fiel de Cristo.',
      ],
      keyWorks: const [
        'Sobre a Unidade da Igreja Católica',
        'Sobre a Oração do Senhor',
        'Epístolas',
      ],
      quote: 'Não pode ter Deus por Pai quem não tem a Igreja por Mãe.',
      imageAsset: 'assets/patristica/cipriano.jpg',
    ),
    ChurchFather(
      id: 'atanasio-alexandria',
      order: 9,
      name: 'Santo Atanásio de Alexandria',
      title: 'Patriarca de Alexandria · Doutor da Igreja',
      period: 'c. 296–373',
      origin: 'Alexandria (Egito)',
      group: PatristicGroup.greek,
      summary:
          'Baluarte da fé do Concílio de Niceia na plena divindade de Cristo, enfrentou cinco exílios sem ceder ao arianismo.',
      biography: const [
        'Ainda jovem diácono, Atanásio acompanhou o bispo Alexandre no Concílio de Niceia (325) e logo se tornou Patriarca de Alexandria por quarenta e cinco anos marcados por intensas lutas doutrinárias.',
        'Defendeu incansavelmente que o Filho é consubstancial ao Pai porque somente Deus em pessoa pode salvar e divinizar o ser humano. Escreveu também a célebre "Vida de Santo Antão".',
      ],
      keyWorks: const [
        'Sobre a Encarnação do Verbo',
        'Vida de Santo Antão',
        'Discursos contra os Arianos',
      ],
      quote: 'O Filho de Deus fez-se homem para que nós nos tornássemos filhos de Deus.',
      imageAsset: 'assets/patristica/atanasio.jpg',
    ),
    ChurchFather(
      id: 'efrem-siria',
      order: 10,
      name: 'Santo Efrém da Síria',
      title: 'Diácono e Poeta · Doutor da Igreja',
      period: 'c. 306–373',
      origin: 'Nísibis e Edessa (Mesopotâmia)',
      group: PatristicGroup.greek,
      summary:
          'Conhecido como a "Harpa do Espírito Santo", expressou a teologia bíblica em hinos líricos cantados pelas comunidades siríacas.',
      biography: const [
        'Diácono natural de Nísibis que se mudou para Edessa quando a fronteira romana caiu sob domínio persa, Efrém dedicou-se ao ensino bíblico, ao cuidado dos famintos e à poesia litúrgica.',
        'Preferiu cantar a fé por meio de hinos acessíveis ao povo em vez de tratados áridos, influenciando a espiritualidade de todo o cristianismo oriental.',
      ],
      keyWorks: const [
        'Hinos sobre a Fé',
        'Hinos sobre o Paraíso',
        'Comentário ao Diatessaron',
      ],
      quote:
          'Feliz quem se tornou para o outro sinal da mansidão e da misericórdia de Deus.',
      imageAsset: 'assets/patristica/efrem.jpg',
    ),
    ChurchFather(
      id: 'cirilo-jerusalem',
      order: 11,
      name: 'São Cirilo de Jerusalém',
      title: 'Patriarca de Jerusalém · Doutor da Igreja',
      period: 'c. 315–386',
      origin: 'Jerusalém',
      group: PatristicGroup.greek,
      summary:
          'Bispo da Cidade Santa famoso pelas catequeses que preparavam os batizandos e explicavam os sacramentos pascais.',
      biography: const [
        'Ordenado presbítero e depois bispo de Jerusalém por volta de 348, Cirilo sofreu vários exílios por defender a fé nicena em meio às controvérsias do século IV.',
        'Suas "Catequeses" dirigidas aos catecúmenos e neófitos junto ao Santo Sepulcro são um tesouro para compreender como a Igreja antiga introduzia os fiéis no Credo, no Batismo e na Eucaristia.',
      ],
      keyWorks: const [
        'Catequeses Batismais',
        'Catequeses Mistagógicas',
      ],
      quote:
          'A água batismal não apenas lava o corpo, mas o Espírito sela a alma para a vida eterna.',
      imageAsset: 'assets/patristica/cirilo_jerusalem.jpg',
    ),
    ChurchFather(
      id: 'basilio-magno',
      order: 12,
      name: 'São Basílio Magno',
      title: 'Bispo de Cesareia · Doutor da Igreja',
      period: 'c. 330–379',
      origin: 'Cesareia da Capadócia (atual Turquia)',
      group: PatristicGroup.greek,
      summary:
          'Um dos grandes Padres Capadócios, organizou a vida monástica oriental, defendeu o Espírito Santo e criou a "Basiliada" para os pobres.',
      biography: const [
        'Após brilhante formação em Constantinopla e Atenas ao lado de São Gregório Nazianzeno, Basílio abraçou a vida monástica e tornou-se bispo de Cesareia da Capadócia em 370.',
        'Fundou um complexo de hospitais, albergues e oficinas para os pobres chamado "Basiliada", deu regras duradouras aos monges do Oriente e escreveu o tratado clássico sobre a divindade do Espírito Santo.',
      ],
      keyWorks: const [
        'Sobre o Espírito Santo',
        'Regras Monásticas',
        'Homilias sobre o Hexameron',
      ],
      quote:
          'O pão que guardas em tua dispensa pertence ao faminto; a túnica no teu armário pertence ao nu.',
      imageAsset: 'assets/patristica/basilio.jpg',
    ),
    ChurchFather(
      id: 'gregorio-nazianzeno',
      order: 13,
      name: 'São Gregório Nazianzeno',
      title: 'Patriarca de Constantinopla · O Teólogo',
      period: 'c. 329–390',
      origin: 'Arianzo, Capadócia',
      group: PatristicGroup.greek,
      summary:
          'Amigo íntimo de São Basílio, proclamou a fé na Santíssima Trindade nos célebres "Cinco Discursos Teológicos" em Constantinopla.',
      biography: const [
        'Poeta sensível e amante do recolhimento contemplativo, Gregório foi chamado a pregar em Constantinopla num momento em que quase todas as igrejas da capital estavam sob domínio ariano.',
        'Seus "Cinco Discursos Teológicos" prepararam a definição trinitária do Concílio de Constantinopla de 381, valendo-lhe na tradição oriental o título singular de "O Teólogo".',
      ],
      keyWorks: const [
        'Cinco Discursos Teológicos',
        'Poemas Teológicos e Autobiográficos',
      ],
      quote: 'O que não foi assumido por Cristo não foi curado.',
      imageAsset: 'assets/patristica/gregorio_nazianzo.jpg',
    ),
    ChurchFather(
      id: 'gregorio-nissa',
      order: 14,
      name: 'São Gregório de Nissa',
      title: 'Bispo de Nissa · Pai da Mística Cristã',
      period: 'c. 335–395',
      origin: 'Cesareia da Capadócia',
      group: PatristicGroup.greek,
      summary:
          'Irmão mais novo de São Basílio, aprofundou a teologia da Trindade e o caminho infinito da alma ao encontro de Deus.',
      biography: const [
        'Casado antes de ser eleito bispo de Nissa em 371 por iniciativa de seu irmão Basílio, Gregório destacou-se pela profundidade filosófica e espiritual de seus escritos.',
        'Participou do Concílio de Constantinopla (381) e descreveu a vida espiritual como uma "epéctase" — um avanço contínuo e alegre no conhecimento e no amor de um Deus infinito.',
      ],
      keyWorks: const [
        'Vida de Moisés',
        'Grande Discurso Catequético',
        'Homilias sobre o Cântico dos Cânticos',
      ],
      quote:
          'Na vida espiritual, não parar jamais de avançar rumo ao bem é a verdadeira perfeição.',
      imageAsset: 'assets/patristica/gregorio_nissa.jpg',
    ),
    ChurchFather(
      id: 'ambrosio-milao',
      order: 15,
      name: 'Santo Ambrósio de Milão',
      title: 'Bispo de Milão · Doutor da Igreja',
      period: 'c. 339–397',
      origin: 'Tréveris (atuou em Milão, Itália)',
      group: PatristicGroup.latin,
      summary:
          'Governador romano aclamado bispo pelo povo, renovou o canto litúrgico e conduziu Santo Agostinho ao batismo.',
      biography: const [
        'Enquanto exercia o cargo de governador imperial em Milão tentando apaziguar uma eleição episcopal em 374, o povo o aclamou bispo quando ainda era catecúmeno.',
        'Batizado e ordenado em uma semana, Ambrósio entregou-se ao estudo das Escrituras, defendeu a independência moral da Igreja diante dos imperadores e tocou o coração de Santo Agostinho.',
      ],
      keyWorks: const [
        'Sobre os Mistérios',
        'Sobre os Deveres dos Ministros',
        'Hinos Litúrgicos',
      ],
      quote: 'Onde está Pedro, aí está a Igreja; onde está a Igreja, aí está a vida eterna.',
      imageAsset: 'assets/patristica/ambrosio.jpg',
    ),
    ChurchFather(
      id: 'joao-crisostomo',
      order: 16,
      name: 'São João Crisóstomo',
      title: 'Patriarca de Constantinopla · "Boca de Ouro"',
      period: 'c. 347–407',
      origin: 'Antioquia da Síria',
      group: PatristicGroup.greek,
      summary:
          'O maior pregador do Oriente cristão, comentou os Evangelhos e as cartas de Paulo unindo rigor bíblico e defesa dos pobres.',
      biography: const [
        'Formado em retórica em Antioquia e depois eremita nas montanhas, João foi ordenado sacerdote e encantou os ouvintes pela clareza bíblica e coragem moral, recebendo o apelido de "Crisóstomo" (Boca de Ouro).',
        'Nomeado Patriarca de Constantinopla em 398, pregou contra o luxo indiferente à miséria e reformou o clero, sofrendo perseguições políticas e morrendo no exílio em 407.',
      ],
      keyWorks: const [
        'Homilias sobre São Mateus',
        'Homilias sobre as Cartas de São Paulo',
        'Tratado sobre o Sacerdócio',
      ],
      quote:
          'Queres honrar o Corpo de Cristo? Não o desprezes quando o encontrares nu nos pobres.',
      imageAsset: 'assets/patristica/joao_crisostomo.jpg',
    ),
    ChurchFather(
      id: 'jeronimo',
      order: 17,
      name: 'São Jerônimo',
      title: 'Presbítero e Biblista · Doutor da Igreja',
      period: 'c. 347–420',
      origin: 'Estridão (Dalmácia) · viveu em Belém',
      group: PatristicGroup.latin,
      summary:
          'Mestre das línguas bíblicas que traduziu a Sagrada Escritura para o latim na Vulgata, vivendo em oração e estudo em Belém.',
      biography: const [
        'Estudioso apaixonado da literatura clássica em Roma e depois eremita no deserto da Síria, Jerônimo foi encarregado pelo Papa São Dâmaso I de revisar e traduzir os livros bíblicos para o latim.',
        'Estabeleceu-se em Belém junto à gruta da Natividade, onde aprendeu hebraico com rabinos locais e produziu a Vulgata e inúmeros comentários bíblicos usados por mais de quinze séculos.',
      ],
      keyWorks: const [
        'Tradução Latina da Bíblia (Vulgata)',
        'Comentários aos Profetas e Evangelhos',
        'Sobre os Homens Ilustres',
      ],
      quote: 'Ignorar as Escrituras é ignorar o próprio Cristo.',
      imageAsset: 'assets/patristica/jeronimo.jpg',
    ),
    ChurchFather(
      id: 'agostinho-hipona',
      order: 18,
      name: 'Santo Agostinho de Hipona',
      title: 'Bispo de Hipona · Doutor da Graça',
      period: '354–430',
      origin: 'Tagaste (Norte da África)',
      group: PatristicGroup.latin,
      summary:
          'Autor das "Confissões" e de "A Cidade de Deus", sua reflexão sobre a graça, o tempo e o amor moldou todo o Ocidente cristão.',
      biography: const [
        'Após uma juventude inquieta dividida entre a busca intelectual e as paixões humanas, Agostinho encontrou a fé católica em Milão sob a influência das orações de Santa Mônica e da pregação de Santo Ambrósio.',
        'Batizado em 387, retornou à África e tornou-se bispo de Hipona, onde escreveu obras monumentais sobre a Trindade, a Escritura e a graça divina, falecendo enquanto a cidade era cercada em 430.',
      ],
      keyWorks: const [
        'Confissões',
        'A Cidade de Deus',
        'Sobre a Trindade',
        'Sobre a Doutrina Cristã',
      ],
      quote:
          'Fizeste-nos para ti, Senhor, e o nosso coração anda inquieto enquanto não repousa em ti.',
      imageAsset: 'assets/patristica/agostinho.jpg',
    ),
    ChurchFather(
      id: 'cirilo-alexandria',
      order: 19,
      name: 'São Cirilo de Alexandria',
      title: 'Patriarca de Alexandria · Doutor da Encarnação',
      period: 'c. 376–444',
      origin: 'Alexandria (Egito)',
      group: PatristicGroup.greek,
      summary:
          'Patriarca que guiou o Concílio de Éfeso em 431 na confissão da unidade de Cristo e de Maria como Mãe de Deus (Theotókos).',
      biography: const [
        'Sobrinho e sucessor do patriarca Teófilo em Alexandria, Cirilo dedicou intensa produção exegética e cristológica para explicar a união pessoal entre a divindade e a humanidade em Jesus Cristo.',
        'No Concílio de Éfeso (431), defendeu que Cristo é um único Filho e Senhor encarnado, garantindo a legitimidade do título mariano de Theotókos (Mãe de Deus).',
      ],
      keyWorks: const [
        'Comentário ao Evangelho de São João',
        'Cartas a Nestório',
        'Que Cristo é Um Só',
      ],
      quote:
          'O Verbo não habitou apenas num homem; Ele próprio se fez carne sem deixar de ser Deus.',
      imageAsset: 'assets/patristica/cirilo_alexandria.jpg',
    ),
    ChurchFather(
      id: 'leao-magno',
      order: 20,
      name: 'São Leão Magno',
      title: 'Bispo de Roma · Papa e Doutor da Igreja',
      period: 'c. 400–461',
      origin: 'Toscana (atuou em Roma)',
      group: PatristicGroup.latin,
      summary:
          'Pontífice cujo "Tomo a Flaviano" iluminou o Concílio de Calcedônia sobre Cristo verdadeiro Deus e verdadeiro homem.',
      biography: const [
        'Diácono influente de Roma e eleito Papa em 440, Leão Magno uniu governo pastoral firme, sermões litúrgicos cristalinos e coragem diplomática diante das invasões de Átila.',
        'Sua carta teológica conhecida como "Tomo a Flaviano" foi aclamada no Concílio de Calcedônia (451) com o famoso brado dos bispos: "Pedro falou pela boca de Leão!".',
      ],
      keyWorks: const [
        'Tomo a Flaviano',
        'Sermões Litúrgicos e Epístolas',
      ],
      quote: 'Reconhece, ó cristão, a tua dignidade, tornado participante da natureza divina.',
      imageAsset: 'assets/papas/retratos/45.jpg',
    ),
    ChurchFather(
      id: 'gregorio-magno',
      order: 21,
      name: 'São Gregório Magno',
      title: 'Bispo de Roma · Papa e Doutor da Igreja',
      period: 'c. 540–604',
      origin: 'Roma',
      group: PatristicGroup.latin,
      summary:
          'Monge eleito Papa que se chamou "servo dos servos de Deus", escreveu a "Regra Pastoral" e impulsionou a missão na Europa.',
      biography: const [
        'Oriundo de nobre família romana, Gregório deixou a prefeitura de Roma para transformar sua casa em mosteiro antes de ser eleito Papa em 590 em meio à peste e à crise social.',
        'Socorreu os pobres, organizou a liturgia e enviou missionários liderados por Santo Agostinho de Cantuária à Inglaterra, marcando a transição da Antiguidade para a Idade Média cristã.',
      ],
      keyWorks: const [
        'Regra Pastoral',
        'Diálogos',
        'Moralia in Job',
      ],
      quote: 'A prova do amor consiste na manifestação das obras.',
      imageAsset: 'assets/papas/retratos/64.png',
    ),
    ChurchFather(
      id: 'joao-damasceno',
      order: 22,
      name: 'São João Damasceno',
      title: 'Presbítero e Monge · Último Padre do Oriente',
      period: 'c. 676–749',
      origin: 'Damasco (Síria) · mosteiro de Mar Saba',
      group: PatristicGroup.greek,
      summary:
          'Sintetizou a teologia patrística grega em "A Fonte do Conhecimento" e defendeu as imagens sacras pela Encarnação.',
      biography: const [
        'Nascido em família cristã influente em Damasco, João retirou-se para o mosteiro de São Sabas, perto de Jerusalém, onde se tornou grande teólogo, pregador e compositor de hinos.',
        'Em sua obra "Exposição da Fé Ortodoxa" reuniu o pensamento dos Padres anteriores e fundamentou a veneração dos ícones no fato de o Deus invisível ter assumido rosto humano em Cristo.',
      ],
      keyWorks: const [
        'A Fonte do Conhecimento (Exposição da Fé Ortodoxa)',
        'Três Discursos em Defesa das Imagens Sagradas',
      ],
      quote:
          'Não adoro a matéria, mas adoro o Criador da matéria, que por mim se fez matéria.',
      imageAsset: 'assets/patristica/joao_damasceno.jpg',
    ),
  ]);
}
