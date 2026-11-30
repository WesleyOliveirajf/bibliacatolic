import 'prayer_catalog.dart';

enum RosaryMysterySet {
  joyful('Mistérios Gozosos', 'Alegria da Encarnação e infância de Jesus'),
  sorrowful('Mistérios Dolorosos', 'Paixão e entrega redentora de Cristo'),
  glorious('Mistérios Gloriosos', 'Ressurreição, Espírito Santo e glória celeste'),
  luminous('Mistérios Luminosos', 'Vida pública e luz do Reino de Deus');

  const RosaryMysterySet(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

class RosaryMystery {
  const RosaryMystery({
    required this.number,
    required this.title,
    required this.reference,
    required this.meditation,
    required this.fruit,
  });

  final int number;
  final String title;
  final String reference;
  final String meditation;
  final String fruit;
}

class DailyRosary {
  const DailyRosary({
    required this.weekdayLabel,
    required this.mysterySet,
    required this.mysteries,
    this.liturgicalNote = '',
  });

  final String weekdayLabel;
  final RosaryMysterySet mysterySet;
  final List<RosaryMystery> mysteries;
  final String liturgicalNote;
}

/// Mistérios e orações tradicionais do Santo Terço conforme o dia da semana.
class RosaryCatalog {
  const RosaryCatalog._();

  static const String crossPrayer =
      'Pelo sinal da Santa Cruz, livrai-nos, Deus, nosso Senhor, dos nossos '
      'inimigos. Em nome do Pai e do Filho e do Espírito Santo. Amém.';

  static const String offeringPrayer =
      'Divino Jesus, nós vos oferecemos este Terço que vamos rezar, meditando '
      'nos mistérios da vossa Redenção. Concedei-nos, por intercessão da '
      'Virgem Maria, Mãe de Deus e nossa Mãe, as virtudes que nos são '
      'necessárias para bem rezá-lo e a graça de ganharmos as indulgências '
      'desta santa devoção. Amém.';

  static const String fatimaPrayer =
      'Ó meu Jesus, perdoai-nos, livrai-nos do fogo do inferno, levai as almas '
      'todas para o céu e socorrei principalmente as que mais precisarem.';

  static const String closingThanksgiving =
      'Infinitas graças vos damos, soberana Rainha, pelos benefícios que todos '
      'os dias recebemos de vossas mãos liberais. Dignai-vos, agora e para '
      'sempre, tomar-nos debaixo do vosso poderoso amparo e, para mais vos '
      'obrigar, vos saudamos com uma Salve-Rainha.';

  static String prayerById(String id) => PrayerCatalog.traditional
      .firstWhere((prayer) => prayer.id == id)
      .text;

  static DailyRosary forDate(DateTime date, {String liturgicalSeason = ''}) {
    final weekday = _weekdays[date.weekday - 1];
    final season = liturgicalSeason.toLowerCase();

    var liturgicalNote = '';
    final RosaryMysterySet set;
    switch (date.weekday) {
      case DateTime.monday:
      case DateTime.saturday:
        set = RosaryMysterySet.joyful;
      case DateTime.tuesday:
      case DateTime.friday:
        set = RosaryMysterySet.sorrowful;
      case DateTime.thursday:
        set = RosaryMysterySet.luminous;
      case DateTime.wednesday:
        set = RosaryMysterySet.glorious;
      default:
        if (season.contains('advento') || season.contains('natal')) {
          set = RosaryMysterySet.joyful;
          liturgicalNote =
              'Nos domingos do Advento e do Natal, a tradição privilegia os Mistérios Gozosos.';
        } else if (season.contains('quaresma')) {
          set = RosaryMysterySet.sorrowful;
          liturgicalNote =
              'Nos domingos da Quaresma, a tradição privilegia os Mistérios Dolorosos.';
        } else {
          set = RosaryMysterySet.glorious;
        }
    }

    return DailyRosary(
      weekdayLabel: weekday,
      mysterySet: set,
      mysteries: mysteriesFor(set),
      liturgicalNote: liturgicalNote,
    );
  }

  static List<RosaryMystery> mysteriesFor(RosaryMysterySet set) => switch (set) {
    RosaryMysterySet.joyful => _joyful,
    RosaryMysterySet.sorrowful => _sorrowful,
    RosaryMysterySet.glorious => _glorious,
    RosaryMysterySet.luminous => _luminous,
  };

  static const _weekdays = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];

  static const List<RosaryMystery> _joyful = [
    RosaryMystery(
      number: 1,
      title: 'A Anunciação do Anjo a Nossa Senhora',
      reference: 'Lc 1,26-38',
      meditation:
          'O anjo Gabriel anuncia a Maria que ela será a Mãe do Salvador, e ela responde com fé: "Faça-se em mim segundo a tua palavra".',
      fruit: 'Humildade e disponibilidade à vontade de Deus',
    ),
    RosaryMystery(
      number: 2,
      title: 'A Visitação de Nossa Senhora a Santa Isabel',
      reference: 'Lc 1,39-56',
      meditation:
          'Maria parte apressadamente às montanhas da Judeia para servir sua prima Isabel e proclama o cântico do Magnificat.',
      fruit: 'Caridade fraterna e serviço solícito',
    ),
    RosaryMystery(
      number: 3,
      title: 'O Nascimento de Jesus em Belém',
      reference: 'Lc 2,1-20',
      meditation:
          'Na pobreza da manjedoura de Belém nasce o Filho de Deus, saudado pelos anjos e visitado pelos pastores.',
      fruit: 'Desprendimento e acolhida aos simples',
    ),
    RosaryMystery(
      number: 4,
      title: 'A Apresentação do Menino Jesus no Templo',
      reference: 'Lc 2,22-38',
      meditation:
          'Maria e José apresentam Jesus ao Senhor no Templo, onde o justo Simeão o reconhece como luz das nações.',
      fruit: 'Obediência e pureza de coração',
    ),
    RosaryMystery(
      number: 5,
      title: 'O Encontro do Menino Jesus no Templo',
      reference: 'Lc 2,41-52',
      meditation:
          'Após três dias de busca, Maria e José encontram Jesus entre os doutores, ocupado nas coisas do Pai.',
      fruit: 'Zelo pela Palavra e busca sincera de Deus',
    ),
  ];

  static const List<RosaryMystery> _sorrowful = [
    RosaryMystery(
      number: 1,
      title: 'A Agonia de Jesus no Horto das Oliveiras',
      reference: 'Mt 26,36-46',
      meditation:
          'Em intensa oração no Getsêmani, Jesus entrega sua angústia ao Pai: "Não se faça a minha vontade, mas a tua".',
      fruit: 'Oração perseverante e conformidade com Deus',
    ),
    RosaryMystery(
      number: 2,
      title: 'A Flagelação de Jesus atado à coluna',
      reference: 'Jo 19,1',
      meditation:
          'O Senhor suporta em silêncio os açoites injustos, oferecendo seus sofrimentos pela cura de nossas feridas.',
      fruit: 'Domínio de si e pureza do corpo e da alma',
    ),
    RosaryMystery(
      number: 3,
      title: 'A Coroação de espinhos',
      reference: 'Mt 27,27-31',
      meditation:
          'Zombado pelos soldados com uma coroa de espinhos, Cristo revela que seu reinado é de verdade e mansidão.',
      fruit: 'Coragem diante das humilhações',
    ),
    RosaryMystery(
      number: 4,
      title: 'Jesus carrega a Cruz até o Calvário',
      reference: 'Jo 19,17',
      meditation:
          'Sob o peso do madeiro, Jesus caminha rumo ao Gólgota, encontrando sua Mãe e aceitando a ajuda de Simão Cirineu.',
      fruit: 'Paciência nas provações e solidariedade',
    ),
    RosaryMystery(
      number: 5,
      title: 'A Crucificação e Morte de Jesus na Cruz',
      reference: 'Lc 23,33-46',
      meditation:
          'Do alto da Cruz, Jesus perdoa os algozes, confia Maria ao discípulo amado e entrega seu espírito ao Pai.',
      fruit: 'Perdão generoso e amor até o fim',
    ),
  ];

  static const List<RosaryMystery> _glorious = [
    RosaryMystery(
      number: 1,
      title: 'A Ressurreição de Nosso Senhor Jesus Cristo',
      reference: 'Mc 16,1-8',
      meditation:
          'Na manhã de Páscoa, o túmulo vazio proclama a vitória definitiva da vida sobre o pecado e a morte.',
      fruit: 'Fé viva e esperança pascal',
    ),
    RosaryMystery(
      number: 2,
      title: 'A Ascensão do Senhor ao Céu',
      reference: 'At 1,6-11',
      meditation:
          'Jesus sobe à glória do Pai e envia os discípulos a testemunhar o Evangelho até os confins da terra.',
      fruit: 'Desejo do céu e ardor missionário',
    ),
    RosaryMystery(
      number: 3,
      title: 'A Vinda do Espírito Santo em Pentecostes',
      reference: 'At 2,1-13',
      meditation:
          'Reunidos em oração com Maria no Cenáculo, os apóstolos recebem o Espírito Santo em línguas de fogo.',
      fruit: 'Docilidade ao Espírito e unidade na Igreja',
    ),
    RosaryMystery(
      number: 4,
      title: 'A Assunção de Nossa Senhora ao Céu',
      reference: 'Ap 12,1',
      meditation:
          'Terminada sua caminhada na terra, a Mãe de Deus é elevada em corpo e alma à glória celeste.',
      fruit: 'Esperança na vida eterna e devoção filial',
    ),
    RosaryMystery(
      number: 5,
      title: 'A Coroação de Maria como Rainha do Céu e da Terra',
      reference: 'Ap 12,1',
      meditation:
          'Junto ao trono de seu Filho, Maria intercede como Rainha da Paz e Mãe misericordiosa da Igreja.',
      fruit: 'Confiança na intercessão de Maria',
    ),
  ];

  static const List<RosaryMystery> _luminous = [
    RosaryMystery(
      number: 1,
      title: 'O Batismo de Jesus no rio Jordão',
      reference: 'Mt 3,13-17',
      meditation:
          'Ao sair das águas do Jordão, o céu se abre, o Espírito desce como pomba e o Pai proclama: "Este é o meu Filho amado".',
      fruit: 'Fidelidade às promessas do Batismo',
    ),
    RosaryMystery(
      number: 2,
      title: 'As Bodas de Caná',
      reference: 'Jo 2,1-12',
      meditation:
          'Atendendo ao pedido confiante de Maria — "Fazei tudo o que ele vos disser" — Jesus transforma água em vinho.',
      fruit: 'Confiança em Deus na vida familiar',
    ),
    RosaryMystery(
      number: 3,
      title: 'O Anúncio do Reino de Deus e o convite à conversão',
      reference: 'Mc 1,14-15',
      meditation:
          'Jesus percorre a Galileia proclamando a proximidade do Reino, perdoando os pecadores e chamando à conversão.',
      fruit: 'Conversão diária e escuta do Evangelho',
    ),
    RosaryMystery(
      number: 4,
      title: 'A Transfiguração de Jesus no Monte Tabor',
      reference: 'Lc 9,28-36',
      meditation:
          'Diante de Pedro, Tiago e João, o rosto de Jesus resplandece e o Pai ordena: "Escutai-o!".',
      fruit: 'Contemplação e luz nas horas difíceis',
    ),
    RosaryMystery(
      number: 5,
      title: 'A Instituição da Eucaristia',
      reference: 'Mt 26,26-29',
      meditation:
          'Na Última Ceia, Jesus entrega seu Corpo e seu Sangue sob as espécies do pão e do vinho como alimento de vida eterna.',
      fruit: 'Amor e reverência à Santíssima Eucaristia',
    ),
  ];
}
