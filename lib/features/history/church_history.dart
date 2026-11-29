class ChurchHistoryEra {
  const ChurchHistoryEra({
    required this.id,
    required this.title,
    required this.period,
    required this.paragraphs,
  });

  final String id;
  final String title;
  final String period;
  final List<String> paragraphs;
}

/// Resumo introdutório da história da Igreja Católica, em ordem cronológica.
class ChurchHistory {
  const ChurchHistory._();

  static const eras = <ChurchHistoryEra>[
    ChurchHistoryEra(
      id: 'origens',
      title: 'Origens cristãs',
      period: 'Século I',
      paragraphs: [
        'A Igreja nasce da missão de Jesus de Nazaré, que chamou doze apóstolos. '
            'Entre eles, Pedro recebeu uma responsabilidade especial de liderança '
            '(cf. Mateus 16,18-19).',
        'Segundo os Atos dos Apóstolos, no dia de Pentecostes o Espírito Santo '
            'desceu sobre os discípulos reunidos em Jerusalém, e a comunidade '
            'começou a anunciar o Evangelho publicamente.',
        'Com a pregação de Paulo e de outros missionários, as comunidades se '
            'espalharam pelo Império Romano. Segundo a tradição, Pedro e Paulo '
            'morreram mártires em Roma, por volta dos anos 64 a 67.',
        'Por volta do ano 110, Santo Inácio de Antioquia usou a expressão '
            '"Igreja católica", isto é, universal, para falar da comunidade '
            'inteira dos fiéis.',
      ],
    ),
    ChurchHistoryEra(
      id: 'igreja-primitiva',
      title: 'Igreja primitiva e perseguições',
      period: 'Séculos II e III',
      paragraphs: [
        'Os bispos assumiram a tarefa de guardar a fé recebida dos apóstolos. '
            'A ideia de sucessão apostólica firmou-se como critério de unidade.',
        'Durante cerca de dois séculos, os cristãos foram perseguidos em '
            'diferentes regiões e períodos. Os mártires tornaram-se testemunhos '
            'centrais da fé; Policarpo de Esmirna, morto por volta de 155, é um '
            'dos mais lembrados.',
        'Os Padres da Igreja, como Justino, Irineu de Lião, Tertuliano, Orígenes '
            'e Cipriano, defenderam a fé contra doutrinas falsas e explicaram o '
            'Evangelho às comunidades.',
        'Já se celebrava a Eucaristia no domingo, e o batismo era precedido de '
            'uma preparação dos catecúmenos.',
      ],
    ),
    ChurchHistoryEra(
      id: 'concilios',
      title: 'Liberdade e primeiros concílios',
      period: 'Séculos IV e V',
      paragraphs: [
        'O Edito de Milão (313), dos imperadores Constantino e Licínio, concedeu '
            'liberdade de culto aos cristãos.',
        'Em 380, o imperador Teodósio I tornou o cristianismo religião oficial '
            'do Império.',
        'O Concílio de Niceia (325) condenou o arianismo e afirmou que o Filho é '
            'consubstancial ao Pai. Desse concílio nasceu o Credo niceno, '
            'completado em Constantinopla (381).',
        'O Concílio de Éfeso (431) proclamou Maria como Mãe de Deus (Theotókos). '
            'O de Calcedônia (451) definiu que Cristo tem duas naturezas, divina '
            'e humana, numa só pessoa.',
        'Santo Agostinho (354–430), bispo de Hipona, deixou uma influência '
            'duradoura sobre a teologia cristã.',
      ],
    ),
    ChurchHistoryEra(
      id: 'idade-media',
      title: 'Papado e mosteiros',
      period: 'Séculos VI a XI',
      paragraphs: [
        'Com a queda do Império Romano do Ocidente (476), a Igreja tornou-se uma '
            'das principais forças de organização, educação e cultura na Europa.',
        'O papa Gregório Magno (590–604) fortaleceu a autoridade de Roma e '
            'impulsionou a evangelização de novos povos.',
        'São Bento (c. 480–547) escreveu a Regra que organizou a vida monástica '
            'no Ocidente. Os mosteiros preservaram manuscritos, ensinaram, '
            'trabalharam a terra e acolheram os pobres.',
        'No Natal de 800, o papa Leão III coroou Carlos Magno como imperador, '
            'marco da aliança entre o papado e o poder político no Ocidente.',
        'A reforma do século XI, chamada gregoriana, buscou libertar a Igreja da '
            'interferência de senhores e reis e combater a simonia (a venda de '
            'cargos eclesiásticos) e o concubinato do clero.',
      ],
    ),
    ChurchHistoryEra(
      id: 'cisma-cruzadas',
      title: 'Cisma do Oriente, Cruzadas e universidades',
      period: 'Séculos XI a XIII',
      paragraphs: [
        'Em 1054, a ruptura entre a Igreja de Roma e a de Constantinopla se '
            'consolidou. Dela nasceram as Igrejas ortodoxas, que seguem a tradição '
            'do Oriente. O diálogo entre as duas tradições continua até hoje.',
        'A partir de 1095, papas convocaram as Cruzadas para a Terra Santa. '
            'Elas tiveram motivações religiosas, políticas e econômicas, e deixaram '
            'marcas de violência, como o saque de Constantinopla em 1204.',
        'No século XIII, as ordens mendicantes, como a de São Francisco de Assis '
            'e a de São Domingos, levaram a vida evangélica às cidades e às '
            'universidades.',
        'Tomás de Aquino (c. 1225–1274) buscou harmonizar fé e razão em obras '
            'como a Suma Teológica.',
      ],
    ),
    ChurchHistoryEra(
      id: 'crises',
      title: 'Avignon, Grande Cisma e Inquisição',
      period: 'Séculos XIV e XV',
      paragraphs: [
        'Entre 1309 e 1377, os papas viveram em Avignon, na França. Esse período '
            'é conhecido como Cativeiro de Avignon.',
        'O Grande Cisma do Ocidente (1378–1417) teve dois e depois três papas '
            'disputando a autoridade. O Concílio de Constança encerrou a crise com '
            'a eleição de Martinho V.',
        'A Inquisição medieval surgiu no século XIII para combater heresias. Na '
            'Península Ibérica, as inquisições espanhola (1478) e portuguesa '
            '(1536) ficaram sob controle dos reis, com métodos e abusos que a '
            'própria Igreja depois reconheceu.',
        'No Jubileu de 2000, São João Paulo II pediu perdão por erros cometidos '
            'por cristãos ao longo da história, entre eles o uso da violência '
            'na defesa da verdade.',
      ],
    ),
    ChurchHistoryEra(
      id: 'reforma',
      title: 'Reforma e Concílio de Trento',
      period: 'Século XVI',
      paragraphs: [
        'Em 31 de outubro de 1517, Martinho Lutero divulgou as 95 teses contra a '
            'venda de indulgências, dando início à Reforma Protestante. Zwínglio e '
            'Calvino ampliaram o movimento, e na Inglaterra surgiu a Igreja '
            'Anglicana (1534).',
        'O Concílio de Trento (1545–1563) respondeu com uma profunda reforma '
            'interna: definiu pontos da doutrina católica, orientou a criação de '
            'seminários para formar padres e a publicação de catecismos e livros '
            'litúrgicos.',
        'A Companhia de Jesus, fundada por Inácio de Loyola em 1540, teve papel '
            'central na educação e nas missões, inclusive no Brasil a partir de 1549.',
      ],
    ),
    ChurchHistoryEra(
      id: 'modernidade',
      title: 'Iluminismo, revoluções e Vaticano I',
      period: 'Séculos XVIII e XIX',
      paragraphs: [
        'O Iluminismo e as revoluções liberais questionaram a autoridade religiosa '
            'e a ligação entre Igreja e Estado.',
        'Durante a Revolução Francesa (1789), bens da Igreja foram confiscados e '
            'o clero passou a ser submetido ao Estado. Em 1801, Napoleão assinou '
            'uma concordata com a Santa Sé, restabelecendo a relação entre ambos.',
        'O Concílio Vaticano I (1869–1870), interrompido pela guerra, definiu a '
            'infalibilidade do papa em matérias de fé e moral quando ensina ex '
            'cathedra.',
        'Em 1870, os Estados Pontifícios foram anexados ao Reino da Itália. Os '
            'papas passaram a considerar-se "prisioneiros" no Vaticano até o '
            'Tratado de Latrão (1929), que criou o Estado da Cidade do Vaticano.',
        'Em 1891, a encíclica Rerum Novarum, do papa Leão XIII, inaugurou a '
            'doutrina social da Igreja.',
      ],
    ),
    ChurchHistoryEra(
      id: 'vaticano-ii',
      title: 'Guerras e Concílio Vaticano II',
      period: 'Século XX',
      paragraphs: [
        'Durante as guerras mundiais, a Igreja buscou a paz e prestou assistência '
            'às vítimas. O pontificado de Pio XII é, até hoje, objeto de debates '
            'históricos sobre sua atuação na Segunda Guerra.',
        'O papa João XXIII convocou o Concílio Vaticano II, realizado de 1962 a '
            '1965, para renovar a Igreja e dialogar com o mundo moderno.',
        'Entre as decisões: a liturgia passou a admitir as línguas vernáculas; a '
            'Igreja foi apresentada como Povo de Deus; a liberdade religiosa foi '
            'reconhecida; e o diálogo com outras religiões foi incentivado, na '
            'declaração Nostra Aetate.',
        'Na América Latina, a Conferência de Medellín (1968) aplicou o Concílio à '
            'realidade local e deu força à opção pelos pobres, base da Teologia da '
            'Libertação.',
        'Em 1992, João Paulo II publicou o Catecismo da Igreja Católica, que '
            'resume a fé, a liturgia, a moral e a oração.',
      ],
    ),
    ChurchHistoryEra(
      id: 'seculo-xxi',
      title: 'Tempo presente',
      period: 'Século XXI',
      paragraphs: [
        'Em 2013, Bento XVI renunciou ao pontificado. Foi eleito o cardeal '
            'argentino Jorge Mario Bergoglio, que adotou o nome de Francisco e deu '
            'ênfase à misericórdia, a uma Igreja em saída e ao cuidado da casa comum.',
        'O Sínodo sobre a sinodalidade (2021–2024) propôs uma Igreja que escuta, '
            'caminha junto e participa, com a presença de leigos e mulheres nas '
            'discussões.',
        'Em abril de 2025, o papa Francisco faleceu. Em maio do mesmo ano, foi '
            'eleito o cardeal norte-americano Robert Francis Prevost, que adotou o '
            'nome de Leão XIV.',
      ],
    ),
    ChurchHistoryEra(
      id: 'brasil',
      title: 'A Igreja no Brasil',
      period: 'De 1500 até hoje',
      paragraphs: [
        'A primeira missa no Brasil foi celebrada em 26 de abril de 1500, na '
            'chegada da frota de Pedro Álvares Cabral.',
        'No período colonial, a Igreja esteve unida à Coroa portuguesa pelo '
            'padroado. Os jesuítas, chegados em 1549, fundaram colégios e '
            'catequizaram povos indígenas, até serem expulsos pelo Marquês de Pombal em 1759.',
        'Em 1717, pescadores encontraram no rio Paraíba do Sul uma imagem de Nossa '
            'Senhora, hoje venerada como Nossa Senhora Aparecida. Ela foi '
            'proclamada padroeira do Brasil pelo papa Pio XI, em 1930.',
        'Com a Proclamação da República, em 1889, o Estado separou-se da Igreja. A '
            'Constituição de 1891 instituiu a laicidade do Estado.',
        'Em 1952 foi criada a Conferência Nacional dos Bispos do Brasil (CNBB). '
            'Nas décadas de 1960 e 1970, as Comunidades Eclesiais de Base ganharam '
            'força, e a Igreja teve papel importante na defesa dos direitos humanos '
            'durante a ditadura militar.',
        'A V Conferência de Aparecida (2007) reuniu bispos da América Latina e do '
            'Caribe e reafirmou a missão dos discípulos e o compromisso com os mais '
            'pobres.',
      ],
    ),
  ];
}
