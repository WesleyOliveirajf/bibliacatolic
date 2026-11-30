import '../models/liturgy_models.dart';
import 'search_text.dart';

/// Catálogo local de santos e celebrações do calendário católico por data.
///
/// Reúne resumos históricos originais e orações tradicionais ou litúrgicas
/// para exibição na tela "Hoje" e na página de detalhe do santo do dia.
class SaintCatalog {
  const SaintCatalog._();

  static DailySaint forDate(
    DateTime date, {
    String celebrationTitle = '',
    String collectPrayer = '',
  }) {
    final titleMatch = _matchByTitle(celebrationTitle);
    if (titleMatch != null) {
      return _withResolvedImage(titleMatch);
    }

    final key =
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final byDate = _saintsByMonthDay[key];
    if (byDate != null) {
      return _withResolvedImage(byDate);
    }

    final cleanTitle = celebrationTitle.trim();
    if (_looksLikeSaintCelebration(cleanTitle)) {
      final saintName = _extractSaintName(cleanTitle);
      final formattedDate = _formatDate(date);
      final prayer = collectPrayer.trim().isNotEmpty
          ? collectPrayer.trim()
          : _genericSaintPrayer(saintName);
      final dynamicSaint = DailySaint(
        id: 'saint-$key',
        name: saintName,
        feastDate: formattedDate,
        title: cleanTitle,
        summary:
            'Memória celebrada pela Igreja na liturgia de $formattedDate.',
        historyParagraphs: [
          'Na liturgia de $formattedDate, a Igreja recorda $saintName como '
              'testemunha fiel do Evangelho e exemplo de vida cristã.',
          'Ao longo dos séculos, o culto aos santos convida os fiéis a '
              'contemplar como a graça de Deus atua na história concreta de '
              'homens e mulheres de diferentes épocas e vocações.',
        ],
        prayerTitle: 'Oração do dia',
        prayer: prayer,
      );
      return _withResolvedImage(dynamicSaint);
    }

    final formattedDate = _formatDate(date);
    return DailySaint(
      id: 'comunhao-dos-santos-$key',
      name: 'Todos os Santos e Santas de Deus',
      feastDate: formattedDate,
      title: 'Comunhão dos Santos · Memória diária',
      summary:
          'Recordação das testemunhas da fé inscritas no Martirológio Romano para esta data.',
      historyParagraphs: [
        'Todos os dias do ano, o Martirológio Romano lembra mártires, '
            'pastores, religiosos e fiéis leigos que responderam com '
            'generosidade ao chamado de Cristo em diversas épocas e lugares.',
        'Na tradição católica, celebrar os santos não significa apenas '
            'olhar para o passado, mas reconhecer a comunhão viva que une a '
            'Igreja peregrina na terra à Igreja gloriosa no céu.',
      ],
      prayerTitle: 'Oração a todos os santos',
      prayer:
          'Todos os santos e santas de Deus, que contemplais a face do Pai, '
          'intercedei por nós. Ajudai-nos a viver o Evangelho com fé, esperança '
          'e caridade, seguindo vosso exemplo de fidelidade a Cristo no '
          'serviço aos irmãos. Amém.',
      imageAsset: 'assets/liturgy/pentecostes.jpg',
    );
  }

  static DailySaint forLiturgicalDay(LiturgicalDay day, [DateTime? date]) {
    if (day.saint != null) return day.saint!;
    final parsed = DateTime.tryParse(day.isoDate) ?? date ?? DateTime.now();
    return forDate(parsed, celebrationTitle: day.celebrationTitle);
  }

  static DailySaint _withResolvedImage(DailySaint saint) {
    final asset = _customPortraits[saint.id] ?? _imageForSaint(saint);
    return DailySaint(
      id: saint.id,
      name: saint.name,
      feastDate: saint.feastDate,
      title: saint.title,
      summary: saint.summary,
      historyParagraphs: saint.historyParagraphs,
      prayer: saint.prayer,
      prayerTitle: saint.prayerTitle,
      imageAsset: asset,
    );
  }

  static const Map<String, String> _customPortraits = {
    'santo-andre-apostolo': 'assets/santos/santo-andre-apostolo.jpg',
    'sao-francisco-xavier': 'assets/santos/sao-francisco-xavier.jpg',
  };

  static String _imageForSaint(DailySaint saint) {
    final combined = normalizeForSearch(
      '${saint.id} ${saint.name} ${saint.title}',
    );
    if (combined.contains('nossa senhora') ||
        combined.contains('santa maria') ||
        combined.contains('imaculada') ||
        combined.contains('assuncao') ||
        combined.contains('anunciacao') ||
        combined.contains('aparecida')) {
      return 'assets/liturgy/aparecida.jpg';
    }
    if (combined.contains('natal') ||
        combined.contains('inocentes') ||
        combined.contains('sagrada familia')) {
      return 'assets/liturgy/natal.jpg';
    }
    if (combined.contains('madalena') ||
        combined.contains('tome') ||
        combined.contains('lazaro')) {
      return 'assets/liturgy/pascoa-emaus.jpg';
    }
    if (combined.contains('antao') ||
        combined.contains('escolastica') ||
        combined.contains('bento') ||
        combined.contains('clara') ||
        combined.contains('foucauld') ||
        combined.contains('sabas') ||
        combined.contains('cruz') ||
        combined.contains('teresinha') ||
        combined.contains('teresa de jesus') ||
        combined.contains('silos')) {
      return 'assets/liturgy/advento-lanterna.jpg';
    }
    if (combined.contains('martir')) {
      return 'assets/liturgy/quaresma.jpg';
    }
    if (combined.contains('doutor') ||
        combined.contains('papa') ||
        combined.contains('bispo') ||
        combined.contains('vianney')) {
      return 'assets/liturgy/eucaristia.jpg';
    }
    if (combined.contains('apostolo') ||
        combined.contains('todos os santos') ||
        combined.contains('arcanjos')) {
      return 'assets/liturgy/pentecostes.jpg';
    }
    return 'assets/liturgy/comum-semeador.jpg';
  }

  static DailySaint? _matchByTitle(String rawTitle) {
    final normalized = normalizeForSearch(rawTitle);
    if (normalized.isEmpty) return null;

    for (final saint in _saintsByMonthDay.values) {
      final saintNorm = normalizeForSearch(saint.name);
      final baseName = saintNorm.split(',').first.trim();
      if (baseName.length >= 6 && normalized.contains(baseName)) {
        return saint;
      }
    }
    return null;
  }

  static bool _looksLikeSaintCelebration(String title) {
    if (title.isEmpty) return false;
    final lower = normalizeForSearch(title);
    return lower.startsWith('sao ') ||
        lower.startsWith('santa ') ||
        lower.startsWith('santo ') ||
        lower.startsWith('santos ') ||
        lower.startsWith('santas ') ||
        lower.startsWith('beato ') ||
        lower.startsWith('beata ') ||
        lower.startsWith('nossa senhora') ||
        lower.contains('imaculada conceicao') ||
        lower.contains('martires');
  }

  static String _extractSaintName(String title) {
    var result = title.trim();
    for (final suffix in const [
      ', Solenidade',
      ', solenidade',
      ', Festa',
      ', festa',
      ', Memória Obrigatória',
      ', Memória obrigatória',
      ', Memória Facultativa',
      ', Memória facultativa',
      ', Memória',
      ', memória',
    ]) {
      if (result.endsWith(suffix)) {
        result = result.substring(0, result.length - suffix.length).trim();
        break;
      }
    }
    return result;
  }

  static String _genericSaintPrayer(String saintName) =>
      'Senhor nosso Deus, que em $saintName nos destes um testemunho vivo '
      'de fidelidade ao Evangelho, concedei-nos, por sua intercessão, crescer '
      'na fé, na esperança e na caridade a cada dia. Por Cristo, nosso '
      'Senhor. Amém.';

  static String _formatDate(DateTime date) =>
      '${date.day} de ${_months[date.month - 1]}';

  static const _months = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  static const Map<String, DailySaint> _saintsByMonthDay = {
    '01-01': DailySaint(
      id: 'santa-maria-mae-de-deus',
      name: 'Santa Maria, Mãe de Deus',
      feastDate: '1 de janeiro',
      title: 'Solenidade · Oitava do Natal',
      summary:
          'A Igreja contempla Maria como Theotókos, a Mãe de Deus, no primeiro dia do ano civil.',
      historyParagraphs: [
        'Desde os primeiros séculos, os cristãos veneraram a Virgem Maria '
            'como verdadeira Mãe de Deus, título proclamado solenemente pelo '
            'Concílio de Éfeso em 431.',
        'Ao iniciar o ano sob o olhar materno de Maria, a Igreja pede o dom '
            'da paz para todos os povos e contempla aquela que guardava todas '
            'as palavras de Deus no coração.',
      ],
      prayerTitle: 'Oração a Santa Maria, Mãe de Deus',
      prayer:
          'Santa Maria, Mãe de Deus, que acolhestes com fé o Verbo eterno e o '
          'trouxestes ao mundo, abençoai este novo tempo sob a proteção do '
          'vosso Filho. Alcançai-nos um coração manso, atento à Palavra e '
          'construtor da paz. Amém.',
    ),
    '01-02': DailySaint(
      id: 'sao-basilio-e-sao-gregorio',
      name: 'São Basílio Magno e São Gregório Nazianzeno',
      feastDate: '2 de janeiro',
      title: 'Bispos e Doutores da Igreja · Memória',
      summary:
          'Grandes amigos e pastores do século IV que defenderam a fé trinitária e cuidaram dos pobres.',
      historyParagraphs: [
        'Nascidos na Capadócia por volta de 330, Basílio e Gregório '
            'aprofundaram uma sólida amizade nos estudos em Atenas antes de '
            'se dedicarem à vida monástica e ao serviço episcopal.',
        'Basílio organizou instituições de caridade em Cesareia e deu regras '
            'duradouras ao monaquismo oriental; Gregório destacou-se pela '
            'profundidade teológica com que defendeu a divindade de Cristo e '
            'do Espírito Santo.',
      ],
      prayerTitle: 'Oração a São Basílio e São Gregório',
      prayer:
          'Ó Deus, que iluminastes a vossa Igreja com o exemplo e a doutrina '
          'de São Basílio e São Gregório, concedei-nos aprender com humildade '
          'a vossa verdade e praticá-la fielmente na caridade. Por Cristo, '
          'nosso Senhor. Amém.',
    ),
    '01-17': DailySaint(
      id: 'santo-antao',
      name: 'Santo Antão, Abade',
      feastDate: '17 de janeiro',
      title: 'Abade · Pai do monaquismo',
      summary:
          'Eremita egípcio do século III–IV que deixou todos os bens para seguir Cristo no deserto.',
      historyParagraphs: [
        'Nascido no Egito por volta de 251, Antão ouviu na igreja o convite '
            'do Evangelho para vender tudo e dar aos pobres, abraçando uma vida '
            'de oração, trabalho manual e combate espiritual no deserto.',
        'Sua vida foi narrada por Santo Atanásio e inspirou gerações de '
            'monges no Oriente e no Ocidente, mostrando que a solidão vivida '
            'com Deus gera profunda fraternidade.',
      ],
      prayerTitle: 'Oração a Santo Antão',
      prayer:
          'Senhor Deus, que chamastes Santo Antão a servir-vos no silêncio do '
          'deserto, dai-nos discernimento para reconhecer a vossa voz e '
          'fortaleza para vencer as tentações de cada dia. Amém.',
    ),
    '01-20': DailySaint(
      id: 'sao-sebastiao',
      name: 'São Sebastião',
      feastDate: '20 de janeiro',
      title: 'Mártir · Memória',
      summary:
          'Soldado cristão do século III que confortou os prisioneiros e deu a vida por Cristo em Roma.',
      historyParagraphs: [
        'Oficial da guarda imperial em Roma durante o reinado de '
            'Diocleciano, Sebastião aproveitava sua posição para visitar e '
            'encorajar os cristãos encarcerados por causa da fé.',
        'Descoberto e condenado à morte por volta de 288, sobreviveu à '
            'execução com flechas e voltou a testemunhar diante do imperador, '
            'selando sua fidelidade com o martírio.',
      ],
      prayerTitle: 'Oração a São Sebastião',
      prayer:
          'Glorioso mártir São Sebastião, que não temestes confessar a Cristo '
          'diante das ameaças do mundo, alcançai-nos coragem na fé, proteção '
          'nas adversidades e perseverança no bem. Amém.',
    ),
    '01-21': DailySaint(
      id: 'santa-ines',
      name: 'Santa Inês',
      feastDate: '21 de janeiro',
      title: 'Virgem e Mártir · Memória',
      summary:
          'Jovem mártir romana do século IV venerada por sua pureza, coragem e amor fiel a Cristo.',
      historyParagraphs: [
        'Inês sofreu o martírio em Roma ainda muito jovem, nos primeiros anos '
            'do século IV, recusando renunciar à fé cristã e à consagração de '
            'sua vida ao Senhor.',
        'Desde a Antiguidade seu nome é recordado no Cânon Romano da Missa, '
            'e seu túmulo na Via Nomentana tornou-se local de constante '
            'peregrinação.',
      ],
      prayerTitle: 'Oração a Santa Inês',
      prayer:
          'Santa Inês, que tão jovem oferecestes a vida por amor a Jesus '
          'Cristo, obtende-nos um coração livre, puro e corajoso para '
          'permanecer fiéis ao Evangelho. Amém.',
    ),
    '01-24': DailySaint(
      id: 'sao-francisco-de-sales',
      name: 'São Francisco de Sales',
      feastDate: '24 de janeiro',
      title: 'Bispo e Doutor da Igreja · Memória',
      summary:
          'Bispo de Genebra conhecido pela mansidão pastoral e por ensinar a santidade na vida cotidiana.',
      historyParagraphs: [
        'Nascido na Saboia em 1567, Francisco de Sales exerceu o ministério '
            'episcopal com doçura, paciência e intensa dedicação à pregação e '
            'à orientação espiritual dos leigos.',
        'Em sua obra "Filoteia — Introdução à Vida Devota", mostrou que todos '
            'os cristãos, em qualquer estado de vida, são chamados à união com '
            'Deus. É padroeiro dos escritores e jornalistas católicos.',
      ],
      prayerTitle: 'Oração a São Francisco de Sales',
      prayer:
          'São Francisco de Sales, mestre da mansidão e do amor a Deus, '
          'ensinai-nos a unir firmeza na verdade e delicadeza no trato com '
          'todos, buscando a santidade nas tarefas simples de cada dia. Amém.',
    ),
    '01-25': DailySaint(
      id: 'conversao-de-sao-paulo',
      name: 'Conversão de São Paulo, Apóstolo',
      feastDate: '25 de janeiro',
      title: 'Festa · Apóstolo das Nações',
      summary:
          'O encontro transformador de Saulo com Cristo ressuscitado no caminho de Damasco.',
      historyParagraphs: [
        'Perseguidor zeloso das primeiras comunidades cristãs, Saulo de Tarso '
            'foi alcançado pela graça de Cristo às portas de Damasco, onde '
            'ouviu a voz do Senhor e recebeu o chamado para anunciar o '
            'Evangelho aos povos.',
        'Transformado em apóstolo incansável, Paulo percorreu o mundo '
            'mediterrâneo fundando igrejas e escrevendo cartas que até hoje '
            'alimentam a fé cristã.',
      ],
      prayerTitle: 'Oração na Festa de São Paulo',
      prayer:
          'Senhor Jesus, que no caminho de Damasco transformastes Paulo em '
          'apóstolo do vosso Evangelho, convertei também o nosso coração para '
          'que vos reconheçamos presente nos irmãos e anunciemos a vossa '
          'graça. Amém.',
    ),
    '01-28': DailySaint(
      id: 'sao-tomas-de-aquino',
      name: 'São Tomás de Aquino',
      feastDate: '28 de janeiro',
      title: 'Presbítero e Doutor da Igreja · Memória',
      summary:
          'Frade dominicano e teólogo medieval que uniu fé, razão e profunda devoção eucarística.',
      historyParagraphs: [
        'Nascido na Itália por volta de 1225, Tomás ingressou na Ordem dos '
            'Pregadores e ensinou em Paris, Roma e Nápoles, tornando-se uma '
            'das maiores referências filosóficas e teológicas da Igreja.',
        'Autor da "Suma Teológica" e de hinos eucarísticos célebres como o '
            '"Tantum Ergo", recordava que todo estudo verdadeiro nasce da '
            'oração e conduz ao amor a Deus.',
      ],
      prayerTitle: 'Oração de São Tomás de Aquino antes do estudo',
      prayer:
          'Criador inefável, que sois a verdadeira fonte da luz e da '
          'sabedoria, infundi um raio da vossa claridade sobre as trevas da '
          'nossa inteligência. Dai-nos agudeza para entender, capacidade para '
          'reter e graça para falar, por Cristo nosso Senhor. Amém.',
    ),
    '01-31': DailySaint(
      id: 'sao-joao-bosco',
      name: 'São João Bosco',
      feastDate: '31 de janeiro',
      title: 'Presbítero · Pai e mestre da juventude',
      summary:
          'Sacerdote italiano do século XIX que dedicou a vida à educação cristã de jovens pobres.',
      historyParagraphs: [
        'Nascido no Piemonte em 1815, Dom Bosco cresceu na pobreza e '
            'percebeu cedo o chamado para acolher os jovens abandonados de '
            'Turim durante a Revolução Industrial.',
        'Com o método preventivo baseado na razão, na religião e na '
            'amabilidade, fundou a Congregação Salesiana e, com Santa Maria '
            'Mazzarello, as Filhas de Maria Auxiliadora.',
      ],
      prayerTitle: 'Oração a São João Bosco',
      prayer:
          'São João Bosco, pai e mestre da juventude, que com alegria e '
          'caridade acolhestes os jovens mais necessitados, alcançai-nos '
          'esperança ativa, paciência educativa e amor constante à Igreja. '
          'Amém.',
    ),
    '02-03': DailySaint(
      id: 'sao-bras',
      name: 'São Brás',
      feastDate: '3 de fevereiro',
      title: 'Bispo e Mártir · Memória',
      summary:
          'Bispo de Sebaste venerado desde os primeiros séculos como intercessor contra os males da garganta.',
      historyParagraphs: [
        'Médico e depois bispo de Sebaste, na Armênia, Brás retirou-se para '
            'uma gruta durante as perseguições romanas do início do século IV, '
            'onde continuava a socorrer os doentes e os pobres.',
        'Preso e martirizado por volta de 316, ficou famoso pela cura de uma '
            'criança engasgada com uma espinha de peixe, origem da tradicional '
            'bênção das gargantas celebrada em sua memória.',
      ],
      prayerTitle: 'Oração a São Brás',
      prayer:
          'Ó Deus, pela intercessão de São Brás, bispo e mártir, livrai-nos '
          'de todos os males da garganta e de qualquer outra enfermidade, e '
          'dai-nos usar a palavra sempre para o bem e a verdade. Amém.',
    ),
    '02-08': DailySaint(
      id: 'santa-josefina-bakhita',
      name: 'Santa Josefina Bakhita',
      feastDate: '8 de fevereiro',
      title: 'Virgem · Testemunha do perdão e da liberdade',
      summary:
          'Sudanesa que sobreviveu à escravidão, encontrou Cristo na Itália e tornou-se irmã canossiana.',
      historyParagraphs: [
        'Nascida em Darfur por volta de 1869, Bakhita foi sequestrada na '
            'infância e submetida a anos de escravidão e maus-tratos antes de '
            'ser levada à Itália.',
        'Conhecendo a fé cristã junto às Irmãs Canossianas de Veneza, '
            'descobriu em Deus o verdadeiro "Patrão" que ama seus filhos, '
            'perdoou quem a feriu e viveu em humilde serviço até 1947.',
      ],
      prayerTitle: 'Oração a Santa Josefina Bakhita',
      prayer:
          'Santa Josefina Bakhita, que transformastes a dor da escravidão em '
          'cântico de perdão e liberdade em Cristo, intercedei por todas as '
          'pessoas oprimidas e ensinai-nos a amar sem rancor. Amém.',
    ),
    '02-10': DailySaint(
      id: 'santa-escolastica',
      name: 'Santa Escolástica',
      feastDate: '10 de fevereiro',
      title: 'Virgem · Irmã de São Bento',
      summary:
          'Consagrada do século VI que inspirou o ramo feminino da espiritualidade beneditina.',
      historyParagraphs: [
        'Irmã gêmea de São Bento de Núrsia, Escolástica consagrou a vida a '
            'Deus desde a juventude e reunia-se uma vez por ano com o irmão '
            'para partilhar conversas espirituais.',
        'Segundo os Diálogos de São Gregório Magno, em seu último encontro '
            'suplicou em oração que Bento ficasse até o amanhecer; uma '
            'tempestade repentina selou a famosa lição de que "pode mais quem '
            'mais ama".',
      ],
      prayerTitle: 'Oração a Santa Escolástica',
      prayer:
          'Senhor, que ouvistes com ternura a oração confiante de Santa '
          'Escolástica, acendei em nós a chama da caridade para que a nossa '
          'prece seja sempre unida ao amor fraterno. Amém.',
    ),
    '02-11': DailySaint(
      id: 'nossa-senhora-de-lourdes',
      name: 'Nossa Senhora de Lourdes',
      feastDate: '11 de fevereiro',
      title: 'Memória · Dia Mundial do Enfermo',
      summary:
          'As aparições da Virgem Maria a Santa Bernadette Soubirous, em 1858, na gruta de Massabielle.',
      historyParagraphs: [
        'Entre fevereiro e julho de 1858, na cidade francesa de Lourdes, a '
            'Virgem Maria apareceu dezoito vezes à jovem Bernadette Soubirous, '
            'apresentando-se como a Imaculada Conceição e convidando à oração '
            'e à conversão.',
        'Da gruta brotou uma fonte de água associada a inúmeras curas '
            'espirituais e físicas, tornando Lourdes um santuário de consolo '
            'para os doentes do mundo inteiro.',
      ],
      prayerTitle: 'Oração a Nossa Senhora de Lourdes',
      prayer:
          'Nossa Senhora de Lourdes, Imaculada Mãe de misericórdia, olhai com '
          'ternura pelos enfermos e aflitos. Alcançai-nos saúde do corpo e '
          'da alma, confiança na provação e fidelidade à oração. Amém.',
    ),
    '02-20': DailySaint(
      id: 'santos-francisco-e-jacinta-marto',
      name: 'Santos Francisco e Jacinta Marto',
      feastDate: '20 de fevereiro',
      title: 'Pastorinhos de Fátima',
      summary:
          'Irmãos portugueses que receberam as aparições de Fátima em 1917 com sua prima Lúcia.',
      historyParagraphs: [
        'Francisco e Jacinta Marto viviam de maneira simples em Aljustrel, '
            'Portugal, quando testemunharam as aparições do Anjo da Paz e de '
            'Nossa Senhora do Rosário em Fátima, em 1917.',
        'Apesar da pouca idade, abraçaram uma intensa vida de oração do '
            'terço, adoração e sacrifícios pela conversão dos pecadores e pela '
            'paz no mundo.',
      ],
      prayerTitle: 'Oração aos Santos Francisco e Jacinta',
      prayer:
          'Santos Francisco e Jacinta Marto, pequenos amigos de Jesus e de '
          'Nossa Senhora de Fátima, ensinai-nos a rezar com simplicidade de '
          'coração e a oferecer nossos dias pela paz e pela salvação de '
          'todos. Amém.',
    ),
    '02-23': DailySaint(
      id: 'sao-policarpo',
      name: 'São Policarpo de Esmirna',
      feastDate: '23 de fevereiro',
      title: 'Bispo e Mártir · Memória',
      summary:
          'Discípulo do apóstolo São João e bispo de Esmirna que testemunhou Cristo até o martírio.',
      historyParagraphs: [
        'Policarpo foi instruído pelos próprios apóstolos e pastoreou com '
            'fidelidade a Igreja de Esmirna na primeira metade do século II, '
            'sendo amigo de Santo Inácio de Antioquia.',
        'Preso aos oitenta e seis anos e instado a renegar a fé, respondeu '
            'que servira a Cristo por toda a vida e não poderia blasfemar '
            'contra seu Rei e Salvador.',
      ],
      prayerTitle: 'Oração a São Policarpo',
      prayer:
          'Senhor Deus todo-poderoso, nós vos bendizemos pelo testemunho '
          'sereno de São Policarpo. Dai-nos a graça de permanecer fiéis ao '
          'vosso amor em todos os dias da nossa vida. Amém.',
    ),
    '03-07': DailySaint(
      id: 'santas-perpetua-e-felicidade',
      name: 'Santas Perpétua e Felicidade',
      feastDate: '7 de março',
      title: 'Mártires · Memória',
      summary:
          'Duas jovens mães cristãs de Cartago que enfrentaram juntas o martírio no início do século III.',
      historyParagraphs: [
        'Em 203, durante a perseguição em Cartago, a nobre Perpétua e sua '
            'serva Felicidade foram presas enquanto ainda se preparavam para o '
            'batismo, unidas pela mesma fé que superava barreiras sociais.',
        'O relato dos últimos dias de prisão, escrito em parte pela própria '
            'Perpétua, mostra a força da esperança cristã diante da arena.',
      ],
      prayerTitle: 'Oração às Santas Perpétua e Felicidade',
      prayer:
          'Ó Deus, que destes às Santas Perpétua e Felicidade coragem acima '
          'de suas forças na hora do martírio, sustentai-nos nas provações '
          'e fortalecei os laços de fraternidade em vossa Igreja. Amém.',
    ),
    '03-17': DailySaint(
      id: 'sao-patricio',
      name: 'São Patrício',
      feastDate: '17 de março',
      title: 'Bispo · Apóstolo da Irlanda',
      summary:
          'Missionário do século V que evangelizou a Irlanda após ter vivido ali como escravo na juventude.',
      historyParagraphs: [
        'Capturado na Grã-Bretanha e levado como escravo para a Irlanda na '
            'adolescência, Patrício descobriu na solidão do pastoreio uma '
            'intensa vida de oração.',
        'Depois de fugir e tornar-se bispo, retornou por livre escolha ao '
            'povo que o aprisionara, anunciando o Evangelho e formando '
            'comunidades cristãs por toda a ilha.',
      ],
      prayerTitle: 'Oração inspirada em São Patrício',
      prayer:
          'Cristo conosco, Cristo à nossa frente, Cristo atrás de nós, Cristo '
          'em nós, Cristo acima e abaixo de nós. Acompanhai-nos em cada '
          'passo hoje e sempre, pela intercessão de São Patrício. Amém.',
    ),
    '03-19': DailySaint(
      id: 'sao-jose',
      name: 'São José, Esposo da Virgem Maria',
      feastDate: '19 de março',
      title: 'Solenidade · Padroeiro da Igreja Universal',
      summary:
          'Homem justo escolhido por Deus para guardar Maria e educar Jesus em Nazaré.',
      historyParagraphs: [
        'Carpinteiro da casa de Davi, José acolheu com obediência silenciosa '
            'o mistério da encarnação de Jesus, protegendo a Sagrada Família '
            'na fuga para o Egito e na vida cotidiana em Nazaré.',
        'Embora os Evangelhos não registrem nenhuma palavra sua, sua fé '
            'operosa o tornou modelo dos pais, dos trabalhadores e protetor de '
            'toda a Igreja.',
      ],
      prayerTitle: 'Oração a São José',
      prayer:
          'Glorioso São José, guarda fiel de Jesus e esposo puríssimo de '
          'Maria, protegei nossas famílias e nosso trabalho. Ensinai-nos o '
          'silêncio que escuta a Deus e a prontidão que cumpre a sua vontade. '
          'Amém.',
    ),
    '03-25': DailySaint(
      id: 'anunciacao-do-senhor',
      name: 'Anunciação do Senhor',
      feastDate: '25 de março',
      title: 'Solenidade · Encarnação do Verbo',
      summary:
          'O anúncio do anjo Gabriel a Maria e o "sim" que abriu a história para a encarnação de Cristo.',
      historyParagraphs: [
        'Em Nazaré, o anjo Gabriel anunciou a Maria que ela conceberia pelo '
            'Espírito Santo o Filho do Altíssimo. A resposta humilde da Virgem '
            '—"Faça-se em mim segundo a tua palavra"— marcou o início da '
            'redenção.',
        'Celebrada nove meses antes do Natal, esta solenidade convida cada '
            'cristão a renovar sua disponibilidade aos planos de Deus.',
      ],
      prayerTitle: 'Oração da Anunciação',
      prayer:
          'Senhor, que pela anunciação do Anjo nos revelastes a encarnação de '
          'vosso Filho Jesus Cristo, concedei-nos responder à vossa Palavra '
          'com a mesma fé e disponibilidade de Maria. Amém.',
    ),
    '04-04': DailySaint(
      id: 'sao-isidoro-de-sevilha',
      name: 'São Isidoro de Sevilha',
      feastDate: '4 de abril',
      title: 'Bispo e Doutor da Igreja',
      summary:
          'Bispo espanhol dos séculos VI–VII que preservou a cultura cristã e promoveu a formação do clero.',
      historyParagraphs: [
        'Sucessor de seu irmão São Leandro na sé de Sevilha por volta do '
            'ano 600, Isidoro atuou na reorganização pastoral e cultural da '
            'Igreja na Península Ibérica.',
        'Sua obra enciclopédica "Etimologias" transmitiu à Idade Média '
            'vasto conhecimento das Escrituras, da ciência e das artes '
            'liberais.',
      ],
      prayerTitle: 'Oração a São Isidoro de Sevilha',
      prayer:
          'Ó Deus, que enriquecestes São Isidoro com o saber e o zelo '
          'pastoral, ajudai-nos a buscar o conhecimento com humildade e a '
          'colocar toda inteligência a serviço da verdade e da caridade. Amém.',
    ),
    '04-23': DailySaint(
      id: 'sao-jorge',
      name: 'São Jorge',
      feastDate: '23 de abril',
      title: 'Mártir · Testemunha corajosa da fé',
      summary:
          'Mártir dos primeiros séculos celebrado no Oriente e no Ocidente como símbolo de fortaleza cristã.',
      historyParagraphs: [
        'Militar cristão martirizado em Lida, na Palestina, por volta do '
            'início do século IV durante as perseguições de Diocleciano, Jorge '
            'tornou-se um dos mártires mais venerados da cristandade.',
        'A imagem tradicional do combate ao dragão expressa de forma '
            'simbólica a vitória da fé e da graça de Deus sobre as forças do '
            'mal.',
      ],
      prayerTitle: 'Oração a São Jorge',
      prayer:
          'Senhor Deus, que fortalecestes o mártir São Jorge para confessar '
          'o vosso nome diante da perseguição, concedei-nos coragem nas '
          'lutas diárias, retidão de consciência e confiança na vossa proteção. '
          'Amém.',
    ),
    '04-25': DailySaint(
      id: 'sao-marcos-evangelista',
      name: 'São Marcos, Evangelista',
      feastDate: '25 de abril',
      title: 'Festa · Autor do segundo Evangelho',
      summary:
          'Companheiro de São Pedro e de São Paulo, redator do Evangelho segundo Marcos.',
      historyParagraphs: [
        'Discípulo da primeira geração cristã em Jerusalém, Marcos '
            'acompanhou São Paulo e São Barnabé em sua primeira viagem '
            'missionária e tornou-se colaborador próximo de São Pedro em Roma.',
        'Recolhendo a pregação viva de Pedro, escreveu o Evangelho mais '
            'breve e direto do Novo Testamento, tradicionalmente ligado à '
            'Igreja de Alexandria.',
      ],
      prayerTitle: 'Oração a São Marcos Evangelista',
      prayer:
          'Ó Deus, que chamastes São Marcos a anunciar o Evangelho de Jesus '
          'Cristo, dai-nos amar as Sagradas Escrituras e testemunhar com a '
          'vida a Boa-nova que ouvimos. Amém.',
    ),
    '04-29': DailySaint(
      id: 'santa-catarina-de-sena',
      name: 'Santa Catarina de Sena',
      feastDate: '29 de abril',
      title: 'Virgem e Doutora da Igreja · Memória',
      summary:
          'Terceira dominicana do século XIV que aconselhou papas e escreveu o "Diálogo da Divina Providência".',
      historyParagraphs: [
        'Nascida em Sena em 1347, Catarina consagrou-se na Ordem Terceira '
            'Dominicana, cuidando dos enfermos e trabalhando incansavelmente '
            'pela reconciliação das cidades italianas.',
        'Com cartas cheias de ardor apostólico, contribuiu para o retorno do '
            'papado de Avinhão para Roma e deixou escritos místicos que lhe '
            'valeram o título de Doutora da Igreja.',
      ],
      prayerTitle: 'Oração a Santa Catarina de Sena',
      prayer:
          'Santa Catarina de Sena, apaixonada por Cristo e pela Igreja, '
          'acendei em nossos corações o fogo da caridade para que sirvamos '
          'aos mais frágeis com alegria e fidelidade à verdade. Amém.',
    ),
    '05-01': DailySaint(
      id: 'sao-jose-operario',
      name: 'São José Operário',
      feastDate: '1 de maio',
      title: 'Memória · Padroeiro dos trabalhadores',
      summary:
          'A dignidade do trabalho humano iluminada pelo exemplo do carpinteiro de Nazaré.',
      historyParagraphs: [
        'Instituída pelo Papa Pio XII em 1955, esta memória une o Dia do '
            'Trabalho ao testemunho de São José, que sustentou a Sagrada '
            'Família com o labor honesto de suas mãos.',
        'Ao lado de José, Jesus aprendeu o ofício de carpinteiro, '
            'santificando o esforço cotidiano e revelando que todo trabalho '
            'justo coopera com a obra do Criador.',
      ],
      prayerTitle: 'Oração a São José Operário',
      prayer:
          'São José Operário, modelo de todos os que trabalham, abençoai o '
          'pão de cada família, protegei os que procuram emprego e ensinai-nos '
          'a realizar nossas tarefas com justiça, honestidade e amor a Deus. '
          'Amém.',
    ),
    '05-03': DailySaint(
      id: 'sao-filipe-e-sao-tiago',
      name: 'Santos Filipe e Tiago, Apóstolos',
      feastDate: '3 de maio',
      title: 'Festa · Colunas da Igreja apostólica',
      summary:
          'Dois apóstolos do grupo dos Doze que anunciaram Cristo ressuscitado com o próprio testemunho.',
      historyParagraphs: [
        'Filipe, de Betsaida, conduziu Natanael até Jesus e pediu ao Mestre '
            'na Última Ceia: "Mostra-nos o Pai e isso nos basta". Tiago, '
            'chamado o Menor, foi figura de destaque na comunidade de Jerusalém.',
        'Suas relíquias são veneradas juntas na Basílica dos Santos '
            'Apóstolos em Roma, razão pela qual a Igreja celebra sua memória '
            'no mesmo dia.',
      ],
      prayerTitle: 'Oração aos Santos Filipe e Tiago',
      prayer:
          'Ó Deus, que nos alegrais cada ano com a festa dos Apóstolos '
          'Filipe e Tiago, concedei-nos reconhecer em Jesus o caminho, a '
          'verdade e a vida que conduz ao Pai. Amém.',
    ),
    '05-13': DailySaint(
      id: 'nossa-senhora-de-fatima',
      name: 'Nossa Senhora de Fátima',
      feastDate: '13 de maio',
      title: 'Memória · Aparições na Cova da Iria',
      summary:
          'Em 1917, a Mãe de Deus chamou a humanidade à oração do Rosário, à conversão e à paz.',
      historyParagraphs: [
        'No dia 13 de maio de 1917, em Fátima, Portugal, a Virgem Maria '
            'apareceu aos três pastorinhos — Lúcia, Francisco e Jacinta — '
            'pedindo que rezassem o terço todos os dias pela paz.',
        'A mensagem de Fátima recorda o valor da oração perseverante, da '
            'penitência e da confiança no Coração Imaculado de Maria em meio '
            'às crises da história.',
      ],
      prayerTitle: 'Oração a Nossa Senhora de Fátima',
      prayer:
          'Nossa Senhora de Fátima, Mãe de misericórdia, acolhei as nossas '
          'súplicas pela conversão dos corações e pela paz entre as nações. '
          'Guiai-nos sempre até Jesus, fruto bendito do vosso ventre. Amém.',
    ),
    '05-22': DailySaint(
      id: 'santa-rita-de-cassia',
      name: 'Santa Rita de Cássia',
      feastDate: '22 de maio',
      title: 'Religiosa · Advogada das causas impossíveis',
      summary:
          'Esposa, mãe e depois religiosa agostiniana que transformou grandes dores em perdão e paz.',
      historyParagraphs: [
        'Nascida na Úmbria em 1381, Rita viveu o matrimônio e a maternidade '
            'com paciência heroica, perdoando os assassinos de seu marido e '
            'rezando pela salvação de seus dois filhos.',
        'Já viúva, ingressou no mosteiro agostiniano de Cássia, onde viveu '
            'profundamente unida à Paixão de Cristo até a morte em 1457.',
      ],
      prayerTitle: 'Oração a Santa Rita de Cássia',
      prayer:
          'Santa Rita de Cássia, modelo de perdão e esperança nas horas mais '
          'difíceis, apresentai ao Senhor as nossas intenções e alcançai-nos '
          'serenidade para confiar na providência de Deus. Amém.',
    ),
    '06-09': DailySaint(
      id: 'sao-jose-de-anchieta',
      name: 'São José de Anchieta',
      feastDate: '9 de junho',
      title: 'Presbítero · Apóstolo do Brasil',
      summary:
          'Missionário jesuíta do século XVI, educador e poeta que anunciou o Evangelho nas terras brasileiras.',
      historyParagraphs: [
        'Nascido nas Ilhas Canárias em 1534, José de Anchieta chegou ao '
            'Brasil ainda jovem jesuíta, participando da fundação de São Paulo '
            'e aprendendo a língua tupi para catequizar e defender os povos '
            'indígenas.',
        'Unindo estudo, teatro sagrado, poesia e caridade pastoral, foi '
            'canonizado em 2014 e é venerado como padroeiro dos catequistas e '
            'apóstolo do Brasil.',
      ],
      prayerTitle: 'Oração a São José de Anchieta',
      prayer:
          'São José de Anchieta, apóstolo do Brasil, que escrevestes o nome '
          'de Maria nas areias e semeastes o Evangelho com paciência e amor, '
          'abençoai nossa pátria e os que anunciam a fé. Amém.',
    ),
    '06-11': DailySaint(
      id: 'sao-barnabe',
      name: 'São Barnabé, Apóstolo',
      feastDate: '11 de junho',
      title: 'Apóstolo · "Filho da consolação"',
      summary:
          'Companheiro de Paulo e ponte de acolhida na Igreja primitiva de Jerusalém e Antioquia.',
      historyParagraphs: [
        'Judeu levita natural de Chipre, Barnabé vendeu seus bens para '
            'socorrer a comunidade de Jerusalém e acolheu Paulo recém-convertido '
            'quando os discípulos ainda o temiam.',
        'Enviado a Antioquia e depois às primeiras viagens missionárias, '
            'os Atos dos Apóstolos o descrevem como homem bom, cheio do '
            'Espírito Santo e de fé.',
      ],
      prayerTitle: 'Oração a São Barnabé',
      prayer:
          'Ó Deus, que mandastes apartar São Barnabé, homem cheio de fé e do '
          'Espírito Santo, para anunciar o Evangelho às nações, dai-nos '
          'coração generoso para consolar e edificar os irmãos. Amém.',
    ),
    '06-13': DailySaint(
      id: 'santo-antonio-de-padua',
      name: 'Santo Antônio de Pádua',
      feastDate: '13 de junho',
      title: 'Presbítero e Doutor da Igreja · Memória',
      summary:
          'Franciscano nascido em Lisboa, pregador incansável das Escrituras e amigo dos pobres.',
      historyParagraphs: [
        'Batizado Fernando em Lisboa por volta de 1195, ingressou depois na '
            'Ordem Franciscana com o nome de Antônio, destacando-se pelo '
            'profundo conhecimento da Bíblia e pela pregação na Itália e na '
            'França.',
        'Chamado por São Francisco de seu "bispo" por ensinar teologia aos '
            'frades, viveu intensamente a caridade para com os pobres até sua '
            'morte em Pádua, em 1231.',
      ],
      prayerTitle: 'Oração a Santo Antônio',
      prayer:
          'Santo Antônio, fiel seguidor de São Francisco e pregador incansável '
          'do Evangelho, alcançai-nos amor à Palavra de Deus, cuidado pelos '
          'pobres e paz em nossos lares. Amém.',
    ),
    '06-24': DailySaint(
      id: 'sao-joao-batista',
      name: 'Natividade de São João Batista',
      feastDate: '24 de junho',
      title: 'Solenidade · Precursor do Senhor',
      summary:
          'O nascimento daquele que preparou os caminhos de Cristo e o apontou como Cordeiro de Deus.',
      historyParagraphs: [
        'Filho de Zacarias e Isabel na velhice de ambos, João Batista foi '
            'santificado ainda no seio materno na visitação de Maria e '
            'chamado a ser o profeta que prepararia o povo para o Messias.',
        'Com humildade exemplar, resumiu sua missão diante de Jesus dizendo: '
            '"Importa que Ele cresça e que eu diminua".',
      ],
      prayerTitle: 'Oração a São João Batista',
      prayer:
          'Senhor Deus, que suscitastes São João Batista para preparar ao '
          'vosso povo um caminho reto diante de Cristo, dai-nos alegria no '
          'Espírito Santo e humildade para apontar sempre para o Salvador. '
          'Amém.',
    ),
    '06-29': DailySaint(
      id: 'sao-pedro-e-sao-paulo',
      name: 'São Pedro e São Paulo, Apóstolos',
      feastDate: '29 de junho',
      title: 'Solenidade · Colunas da Igreja',
      summary:
          'Os dois grandes apóstolos que selaram em Roma, com o martírio, a fé da Igreja nascente.',
      historyParagraphs: [
        'Simão Pedro, pescador da Galileia chamado por Jesus para confirmar '
            'os irmãos na fé, e Paulo de Tarso, o apóstolo enviado às nações, '
            'representam a unidade e a universalidade missionária da Igreja.',
        'Ambos sofreram o martírio em Roma na década de 60 e continuam a '
            'sustentar os cristãos pelo testemunho da confissão de Cristo e '
            'da fidelidade ao Evangelho.',
      ],
      prayerTitle: 'Oração aos Santos Pedro e Paulo',
      prayer:
          'Ó Deus, que hoje nos dais a santa alegria de celebrar os Apóstolos '
          'São Pedro e São Paulo, concedei à vossa Igreja permanecer sempre '
          'fiel aos seus ensinamentos e firme na unidade da fé. Amém.',
    ),
    '07-03': DailySaint(
      id: 'sao-tome',
      name: 'São Tomé, Apóstolo',
      feastDate: '3 de julho',
      title: 'Festa · "Meu Senhor e meu Deus!"',
      summary:
          'O apóstolo que tocou as chagas do Ressuscitado e professou com vigor a fé em Cristo.',
      historyParagraphs: [
        'Tomé, um dos Doze, desejou ver e tocar as marcas da Paixão após a '
            'Ressurreição; ao encontrar o Senhor vivo, proclamou uma das '
            'maiores confissões de fé do Evangelho: "Meu Senhor e meu Deus!".',
        'Segundo a antiga tradição cristã, levou o anúncio do Evangelho '
            'até a Índia, onde ainda hoje comunidades cristãs guardam sua '
            'memória.',
      ],
      prayerTitle: 'Oração a São Tomé',
      prayer:
          'Senhor Jesus, que acolhestes as dúvidas de São Tomé e as '
          'transformastes em firme profissão de fé, fortalecei nossa '
          'confiança na vossa presença viva entre nós. Amém.',
    ),
    '07-09': DailySaint(
      id: 'santa-paulina',
      name: 'Santa Paulina do Coração Agonizante de Jesus',
      feastDate: '9 de julho',
      title: 'Virgem · Primeira santa canonizada do Brasil',
      summary:
          'Religiosa ítalo-brasileira que dedicou a vida aos doentes, órfãos e antigos escravizados.',
      historyParagraphs: [
        'Amábile Lúcia Visintainer nasceu no Tirol em 1865 e emigrou com a '
            'família para Nova Trento, em Santa Catarina, onde começou a '
            'cuidar dos enfermos e abandonados em um pequeno casebre.',
        'Fundou a Congregação das Irmãzinhas da Imaculada Conceição, '
            'ensinando suas irmãs a confiar sempre na Providência Divina mesmo '
            'nas maiores provações.',
      ],
      prayerTitle: 'Oração a Santa Paulina',
      prayer:
          'Santa Paulina, que servistes a Jesus nos mais necessitados com '
          'mansidão e confiança inabalável na Providência, ensinai-nos a '
          'jamais desanimar e a praticar o bem com alegria. Amém.',
    ),
    '07-11': DailySaint(
      id: 'sao-bento',
      name: 'São Bento, Abade',
      feastDate: '11 de julho',
      title: 'Abade · Padroeiro da Europa',
      summary:
          'Autor da Regra "Ora et labora", que moldou a vida monástica e a cultura cristã do Ocidente.',
      historyParagraphs: [
        'Nascido em Núrsia por volta de 480, Bento retirou-se para Subiaco e '
            'depois fundou o mosteiro de Monte Cassino, onde redigiu sua '
            'célebre Regra marcada pelo equilíbrio entre oração, leitura e '
            'trabalho.',
        'Nada antepor ao amor de Cristo e acolher cada hóspede como o '
            'próprio Senhor são pilares de seu ensinamento espiritual.',
      ],
      prayerTitle: 'Oração a São Bento',
      prayer:
          'São Bento, mestre de oração e trabalho, ajudai-nos a nada colocar '
          'acima do amor de Cristo. Guardai nossos passos contra todo mal e '
          'conduzi nossa casa pelos caminhos do Evangelho. Amém.',
    ),
    '07-22': DailySaint(
      id: 'santa-maria-madalena',
      name: 'Santa Maria Madalena',
      feastDate: '22 de julho',
      title: 'Festa · Apóstola dos apóstolos',
      summary:
          'Discípula fiel que permaneceu junto à cruz e foi a primeira testemunha da Ressurreição.',
      historyParagraphs: [
        'Libertada por Jesus de graves males, Maria de Mágdala acompanhou o '
            'Mestre desde a Galileia até o Calvário, permanecendo junto ao '
            'sepulcro na manhã de Páscoa.',
        'O Senhor ressuscitado chamou-a pelo nome e confiou-lhe o anúncio da '
            'Ressurreição aos apóstolos, motivo pelo qual a tradição a honra '
            'como "apóstola dos apóstolos".',
      ],
      prayerTitle: 'Oração a Santa Maria Madalena',
      prayer:
          'Senhor Deus, que confiastes a Santa Maria Madalena o primeiro '
          'anúncio da alegria pascal, fazei que também nós reconheçamos a '
          'voz do Ressuscitado e o anunciemos com fidelidade. Amém.',
    ),
    '07-25': DailySaint(
      id: 'sao-tiago-maior',
      name: 'São Tiago Maior, Apóstolo',
      feastDate: '25 de julho',
      title: 'Festa · Filho de Zebedeu',
      summary:
          'Pescador da Galileia, irmão de São João e primeiro dos apóstolos a receber o martírio.',
      historyParagraphs: [
        'Chamado por Jesus junto com seu irmão João às margens do mar da '
            'Galileia, Tiago esteve presente na Transfiguração e na agonia do '
            'Getsêmani.',
        'Foi morto à espada em Jerusalém por ordem de Herodes Agripa por '
            'volta do ano 44, e sua sepultura em Santiago de Compostela tornou-se '
            'um dos grandes destinos de peregrinação cristã.',
      ],
      prayerTitle: 'Oração a São Tiago Apóstolo',
      prayer:
          'Ó Deus todo-poderoso, que consagrastes pelo sangue de São Tiago as '
          'primícias da pregação apostólica, fortalecei a vossa Igreja com o '
          'testemunho dele e guiando-nos em nossa peregrinação rumo a vós. '
          'Amém.',
    ),
    '07-26': DailySaint(
      id: 'santos-joaquim-e-ana',
      name: 'Santos Joaquim e Ana',
      feastDate: '26 de julho',
      title: 'Pais da Virgem Maria · Memória',
      summary:
          'Avós de Jesus segundo a tradição cristã, modelos de fé transmitida entre gerações.',
      historyParagraphs: [
        'Na tradição da Igreja, Joaquim e Ana educaram Maria na esperança de '
            'Israel, preparando em seu lar o ambiente de escuta e piedade que '
            'acolheria a promessa divina.',
        'Sua memória lembra a preciosa missão dos pais e dos avós na '
            'transmissão da fé e da sabedoria no seio da família.',
      ],
      prayerTitle: 'Oração aos Santos Joaquim e Ana',
      prayer:
          'Senhor Deus de nossos pais, que concedestes aos Santos Joaquim e '
          'Ana a graça de serem pais da Mãe do vosso Filho, abençoai as '
          'famílias e guardai os avós em todo o mundo. Amém.',
    ),
    '07-31': DailySaint(
      id: 'santo-inacio-de-loyola',
      name: 'Santo Inácio de Loyola',
      feastDate: '31 de julho',
      title: 'Presbítero · Fundador da Companhia de Jesus',
      summary:
          'Militar convertido durante a convalescença que criou os Exercícios Espirituais para a maior glória de Deus.',
      historyParagraphs: [
        'Ferido na batalha de Pamplona em 1521, Íñigo de Loyola descobriu, '
            'ao ler a vida de Cristo e dos santos, a alegria duradoura que '
            'nasce de servir a Deus.',
        'Após estudar em Paris, reuniu companheiros e fundou a Companhia de '
            'Jesus, legando à Igreja os "Exercícios Espirituais" e o lema '
            '"Tudo para a maior glória de Deus".',
      ],
      prayerTitle: 'Oração de Santo Inácio de Loyola',
      prayer:
          'Tomai, Senhor, e recebei toda a minha liberdade, a minha memória, o '
          'meu entendimento e toda a minha vontade. Tudo o que tenho e possuo '
          'vós me destes; a vós, Senhor, o restituo. Dai-me apenas o vosso '
          'amor e a vossa graça, que esta me basta. Amém.',
    ),
    '08-04': DailySaint(
      id: 'sao-joao-maria-vianney',
      name: 'São João Maria Vianney',
      feastDate: '4 de agosto',
      title: 'Presbítero · Cura d’Ars e padroeiro dos párocos',
      summary:
          'Pároco humilde de uma pequena aldeia francesa que renovou milhares de corações pela confissão e oração.',
      historyParagraphs: [
        'Ordenado apesar das dificuldades nos estudos, João Maria Vianney '
            'foi enviado em 1818 à pequena paróquia de Ars, então marcada pela '
            'indiferença religiosa.',
        'Com profunda humildade, penitência, amor à Eucaristia e longas '
            'horas no confessionário, atraiu peregrinos de toda a França até '
            'sua morte em 1859.',
      ],
      prayerTitle: 'Oração a São João Maria Vianney',
      prayer:
          'Senhor, que fizestes de São João Maria Vianney um pastor incansável '
          'na oração e no ministério da reconciliação, abençoai os sacerdotes '
          'e despertai em nós amor ardente à Eucaristia. Amém.',
    ),
    '08-08': DailySaint(
      id: 'sao-domingos-de-gusmao',
      name: 'São Domingos de Gusmão',
      feastDate: '8 de agosto',
      title: 'Presbítero · Fundador dos Dominicanos',
      summary:
          'Pregador castelhano que uniu pobreza evangélica, estudo contemplativo e anúncio da Palavra.',
      historyParagraphs: [
        'Nascido em Caleruega por volta de 1170, Domingos percebeu a '
            'necessidade de responder às heresias não pela força, mas pelo '
            'testemunho de vida simples e pela pregação fundamentada nas '
            'Escrituras.',
        'Fundou a Ordem dos Pregadores, cuja espiritualidade se resume em '
            'contemplar e transmitir aos outros o fruto da contemplação.',
      ],
      prayerTitle: 'Oração a São Domingos',
      prayer:
          'São Domingos, pregador da graça e amigo da verdade, alcançai à '
          'Igreja pastores e fiéis que falem sempre com Deus ou de Deus, '
          'levando a luz do Evangelho a todos. Amém.',
    ),
    '08-10': DailySaint(
      id: 'sao-lourenco',
      name: 'São Lourenço',
      feastDate: '10 de agosto',
      title: 'Diácono e Mártir · Festa',
      summary:
          'Diácono romano do século III que apresentou os pobres como os verdadeiros tesouros da Igreja.',
      historyParagraphs: [
        'Responsável pelos bens e pela assistência aos necessitados da Igreja '
            'de Roma sob o Papa São Sisto II, Lourenço distribuiu os recursos '
            'aos pobres quando o prefeito imperial exigiu os tesouros '
            'eclesiásticos.',
        'Apresentando os enfermos, viúvas e mendigos como a riqueza da '
            'comunidade cristã, sofreu o martírio em 258 com serenidade '
            'memorável.',
      ],
      prayerTitle: 'Oração a São Lourenço',
      prayer:
          'Ó Deus, que destes a São Lourenço um coração ardente no serviço '
          'aos pobres e coragem no martírio, acendei em nós a mesma caridade '
          'alegre para vos servir nos irmãos. Amém.',
    ),
    '08-11': DailySaint(
      id: 'santa-clara-de-assis',
      name: 'Santa Clara de Assis',
      feastDate: '11 de agosto',
      title: 'Virgem · Fundadora das Clarissas',
      summary:
          'Jovem nobre de Assis que seguiu o ideal de pobreza de São Francisco numa vida de clausura e adoração.',
      historyParagraphs: [
        'Tocada pela pregação de São Francisco, Clara deixou sua casa em '
            '1212 e fundou em São Damião a comunidade das Irmãs Pobres, '
            'dedicada à oração contínua e à fraternidade.',
        'Ao defender o privilégio da pobreza evangélica e sustentar Assis com '
            'a oração diante do Santíssimo Sacramento, tornou-se farol de '
            'contemplação cristã.',
      ],
      prayerTitle: 'Oração a Santa Clara de Assis',
      prayer:
          'Santa Clara de Assis, espelho de Cristo pobre e humilde, ensinai-nos '
          'a olhar para o Senhor na oração silenciosa e a encontrar no '
          'desprendimento a verdadeira liberdade do coração. Amém.',
    ),
    '08-14': DailySaint(
      id: 'sao-maximiliano-kolbe',
      name: 'São Maximiliano Maria Kolbe',
      feastDate: '14 de agosto',
      title: 'Presbítero e Mártir · Memória',
      summary:
          'Frade franciscano que entregou a própria vida em Auschwitz no lugar de um pai de família.',
      historyParagraphs: [
        'Nascido na Polônia em 1894, Maximiliano Kolbe fundou a Milícia da '
            'Imaculada e dedicou-se à evangelização pela imprensa e pela '
            'missão no Japão.',
        'Preso no campo de concentração de Auschwitz em 1941, ofereceu-se '
            'voluntariamente para morrer no lugar de outro prisioneiro, '
            'atestando que só o amor é criativo.',
      ],
      prayerTitle: 'Oração a São Maximiliano Kolbe',
      prayer:
          'São Maximiliano Kolbe, mártir da caridade, que vencestes o ódio '
          'com a entrega da própria vida, alcançai-nos coragem para amar '
          'até o fim e consagrar nossos dias ao bem. Amém.',
    ),
    '08-15': DailySaint(
      id: 'assuncao-de-nossa-senhora',
      name: 'Assunção de Nossa Senhora',
      feastDate: '15 de agosto',
      title: 'Solenidade · Maria elevada ao céu',
      summary:
          'A Virgem Maria, terminada a carreira terrestre, foi assunta em corpo e alma à glória celeste.',
      historyParagraphs: [
        'Celebrada desde os primeiros séculos cristãos como a "Dormição" da '
            'Mãe de Deus e definida como dogma em 1950, a Assunção mostra em '
            'Maria o destino de glória preparado para toda a Igreja.',
        'Unida plenamente à vitória pascal de seu Filho, ela intercede como '
            'sinal de esperança segura para os peregrinos na terra.',
      ],
      prayerTitle: 'Oração da Assunção de Nossa Senhora',
      prayer:
          'Ó Deus eterno, que elevastes em corpo e alma à glória do céu a '
          'Imaculada Virgem Maria, Mãe de vosso Filho, fazei que vivamos com '
          'os corações voltados para as realidades do alto. Amém.',
    ),
    '08-27': DailySaint(
      id: 'santa-monica',
      name: 'Santa Mônica',
      feastDate: '27 de agosto',
      title: 'Mãe de Santo Agostinho · Memória',
      summary:
          'Mãe perseverante que acompanhou com lágrimas e orações a conversão de seu filho Agostinho.',
      historyParagraphs: [
        'Nascida no norte da África no século IV, Mônica enfrentou um '
            'matrimônio difícil e anos de angústia ao ver o filho Agostinho '
            'afastado da fé cristã.',
        'Sem jamais perder a esperança, rezou por ele durante décadas até '
            'celebrar o seu batismo em Milão, pouco antes de partir em paz em '
            'Óstia em 387.',
      ],
      prayerTitle: 'Oração a Santa Mônica',
      prayer:
          'Santa Mônica, exemplo de mãe fiel e perseverante na prece, '
          'sustentai todos os pais e mães que rezam pelos seus filhos e '
          'alcançai-lhes a graça da paciência e da esperança em Deus. Amém.',
    ),
    '08-28': DailySaint(
      id: 'santo-agostinho',
      name: 'Santo Agostinho',
      feastDate: '28 de agosto',
      title: 'Bispo e Doutor da Igreja · Memória',
      summary:
          'Filósofo convertido pela graça que se tornou bispo de Hipona e grande doutor do Ocidente.',
      historyParagraphs: [
        'Após uma juventude inquieta em busca da verdade, Agostinho recebeu '
            'o batismo das mãos de Santo Ambrósio em 387 e regressou à África '
            'para viver em comunidade e pastorear a Igreja de Hipona.',
        'Em obras como as "Confissões" e "A Cidade de Deus", expressou a '
            'experiência universal da alma humana: "Fizeste-nos para ti, e o '
            'nosso coração anda inquieto enquanto não repousa em ti".',
      ],
      prayerTitle: 'Oração de Santo Agostinho',
      prayer:
          'Tarde vos amei, ó Beleza tão antiga e tão nova! Estáveis dentro '
          'de mim e eu fora a procurar-vos. Chamastes, clamastes e rompestes '
          'a minha surdez; fazei que o meu coração repouse sempre em vós, '
          'Senhor. Amém.',
    ),
    '09-03': DailySaint(
      id: 'sao-gregorio-magno',
      name: 'São Gregório Magno',
      feastDate: '3 de setembro',
      title: 'Papa e Doutor da Igreja · Memória',
      summary:
          'Pontífice do século VI que se intitulou "servo dos servos de Deus" e renovou a pastoral e a liturgia.',
      historyParagraphs: [
        'De prefeito de Roma a monge e depois Papa em 590, Gregório '
            'socorreu a população durante a peste e a fome, organizou o '
            'patrimônio da Igreja para os pobres e enviou missionários à '
            'Inglaterra.',
        'Sua "Regra Pastoral" orientou bispos durante séculos sobre o '
            'cuidado humilde e compassivo das almas.',
      ],
      prayerTitle: 'Oração a São Gregório Magno',
      prayer:
          'Ó Deus, que conduzis vosso povo com misericórdia, concedei aos '
          'pastores da Igreja o espírito de sabedoria e serviço humilde que '
          'brilhou em São Gregório Magno. Amém.',
    ),
    '09-21': DailySaint(
      id: 'sao-mateus',
      name: 'São Mateus, Apóstolo e Evangelista',
      feastDate: '21 de setembro',
      title: 'Festa · Chamado à mesa da misericórdia',
      summary:
          'Cobrador de impostos em Cafarnaum que deixou tudo ao ouvir Jesus dizer: "Segue-me".',
      historyParagraphs: [
        'Sentado na coletoria de impostos, Mateus recebeu o olhar '
            'misericordioso de Jesus e respondeu imediatamente ao chamado, '
            'preparando um banquete para que outros publicanos também '
            'encontrassem o Senhor.',
        'A tradição cristã associa a ele o primeiro Evangelho, atento ao '
            'cumprimento das promessas do Antigo Testamento em Jesus Cristo.',
      ],
      prayerTitle: 'Oração a São Mateus',
      prayer:
          'Ó Deus de inefável misericórdia, que chamastes Mateus de cobrador '
          'de impostos a apóstolo e evangelista, dai-nos prontidão para deixar '
          'o que nos afasta de vós e seguir fielmente a Jesus. Amém.',
    ),
    '09-23': DailySaint(
      id: 'sao-pio-de-pietrelcina',
      name: 'São Pio de Pietrelcina (Padre Pio)',
      feastDate: '23 de setembro',
      title: 'Presbítero · Memória',
      summary:
          'Frade capuchinho italiano que uniu os estigmas de Cristo ao acolhimento no confessionário.',
      historyParagraphs: [
        'Nascido em Pietrelcina em 1887, Frei Pio viveu por mais de '
            'cinquenta anos no convento de San Giovanni Rotondo, dedicando '
            'horas diárias à celebração da Missa e ao atendimento das '
            'confissões.',
        'Inspirado pela compaixão pelos que sofrem, fundou a "Casa Alívio '
            'do Sofrimento" e repetia com serenidade: "Reza, espera e não te '
            'preocupes".',
      ],
      prayerTitle: 'Oração a São Pio de Pietrelcina',
      prayer:
          'São Pio de Pietrelcina, que carregastes no corpo os sinais da '
          'Paixão do Senhor e acolhestes tantos corações cansados, ensinai-nos '
          'a rezar com perseverança e a confiar plenamente na misericórdia '
          'divina. Amém.',
    ),
    '09-27': DailySaint(
      id: 'sao-vicente-de-paulo',
      name: 'São Vicente de Paulo',
      feastDate: '27 de setembro',
      title: 'Presbítero · Pai da caridade',
      summary:
          'Sacerdote francês do século XVII que organizou a assistência aos pobres, doentes e abandonados.',
      historyParagraphs: [
        'Sensibilizado pelas misérias materiais e espirituais do povo rural '
            'e urbano da França, Vicente de Paulo fundou a Congregação da '
            'Missão e, com Santa Luísa de Marillac, as Filhas da Caridade.',
        'Ensinou que servir aos pobres com ternura e organização concreta é '
            'encontrar o próprio Cristo, inspirando também as Conferências '
            'Vicentinas no mundo todo.',
      ],
      prayerTitle: 'Oração a São Vicente de Paulo',
      prayer:
          'Senhor, que inflamastes o coração de São Vicente de Paulo para '
          'reconhecer e servir Cristo nos mais pobres, tornai nossas mãos '
          'generosas e atentas às necessidades dos irmãos. Amém.',
    ),
    '09-29': DailySaint(
      id: 'arcanjos-miguel-gabriel-rafael',
      name: 'Santos Arcanjos Miguel, Gabriel e Rafael',
      feastDate: '29 de setembro',
      title: 'Festa · Mensageiros de Deus',
      summary:
          'Os três arcanjos mencionados nas Escrituras como servidores da glória e da misericórdia divina.',
      historyParagraphs: [
        'Na Sagrada Escritura, Miguel ("Quem como Deus?") defende o povo '
            'fiel no combate espiritual; Gabriel ("Força de Deus") anuncia a '
            'encarnação do Salvador; e Rafael ("Deus cura") acompanha os '
            'caminhos e traz cura.',
        'Celebrá-los juntos recorda a solicitude constante de Deus que envia '
            'seus mensageiros para guardar e orientar os fiéis.',
      ],
      prayerTitle: 'Oração aos Santos Arcanjos',
      prayer:
          'Ó Deus, que com admirável sabedoria distribuís os ministérios dos '
          'anjos e dos homens, concedei-nos ser protegidos na terra por '
          'aqueles que no céu servem continuamente diante de vós. Amém.',
    ),
    '09-30': DailySaint(
      id: 'sao-jeronimo',
      name: 'São Jerônimo',
      feastDate: '30 de setembro',
      title: 'Presbítero e Doutor da Igreja · Memória',
      summary:
          'Estudioso das línguas bíblicas que traduziu as Escrituras para o latim (Vulgata) em Belém.',
      historyParagraphs: [
        'Nascido na Dalmácia por volta de 347, Jerônimo dedicou longos anos '
            'em Roma e em Belém ao estudo do hebraico e do grego para oferecer '
            'à Igreja uma tradução fiel da Bíblia, conhecida como Vulgata.',
        'Sua célebre frase — "Ignorar as Escrituras é ignorar a Cristo" — '
            'inspira até hoje a leitura orante da Palavra de Deus no Brasil.',
      ],
      prayerTitle: 'Oração a São Jerônimo',
      prayer:
          'Ó Deus, que destes a São Jerônimo um amor apaixonado pela Sagrada '
          'Escritura, fazei que o vosso povo se alimente cada vez mais da '
          'vossa Palavra e encontre nela a fonte da vida. Amém.',
    ),
    '10-01': DailySaint(
      id: 'santa-teresinha',
      name: 'Santa Teresinha do Menino Jesus',
      feastDate: '1 de outubro',
      title: 'Virgem e Doutora da Igreja · Memória',
      summary:
          'Carmelita de Lisieux que ensinou a "pequena via" da infância espiritual e da confiança em Deus.',
      historyParagraphs: [
        'Nascida em Alençon em 1873, Teresa Martin entrou no Carmelo de '
            'Lisieux aos quinze anos e viveu uma existência simples marcada '
            'pelo amor oferecido nos pequenos gestos cotidianos.',
        'Falecida aos vinte e quatro anos, deixou em "História de uma Alma" '
            'a descoberta de que a santidade está ao alcance dos pequenos pelo '
            'amor confiado à misericórdia de Deus. É padroeira das missões.',
      ],
      prayerTitle: 'Oração a Santa Teresinha',
      prayer:
          'Santa Teresinha do Menino Jesus, mestra da pequena via, ensinai-nos '
          'a fazer com grande amor as coisas pequenas de cada dia e a '
          'confiar como filhos na misericórdia do Pai. Amém.',
    ),
    '10-04': DailySaint(
      id: 'sao-francisco-de-assis',
      name: 'São Francisco de Assis',
      feastDate: '4 de outubro',
      title: 'Religioso · O Pobrezinho de Assis',
      summary:
          'Irmão universal que abraçou a pobreza do Evangelho, a paz e o louvor por toda a criação.',
      historyParagraphs: [
        'Nascido em Assis por volta de 1182, Francisco renunciou à riqueza '
            'paterna para viver literalmente o Evangelho, reconstruindo a '
            'Igreja pela humildade, pela fraternidade e pelo cuidado com os '
            'leprosos e marginalizados.',
        'No fim da vida, marcado pelos estigmas de Cristo, compôs o Cântico '
            'das Criaturas, louvando a Deus pelo irmão sol, pela irmã água e '
            'por toda a obra criada.',
      ],
      prayerTitle: 'Oração da Paz (São Francisco)',
      prayer:
          'Senhor, fazei-me instrumento de vossa paz. Onde houver ódio, que '
          'eu leve o amor; onde houver ofensa, que eu leve o perdão; onde '
          'houver desespero, que eu leve a esperança; onde houver trevas, '
          'que eu leve a luz. Amém.',
    ),
    '10-12': DailySaint(
      id: 'nossa-senhora-aparecida',
      name: 'Nossa Senhora da Conceição Aparecida',
      feastDate: '12 de outubro',
      title: 'Solenidade Nacional · Padroeira do Brasil',
      summary:
          'A imagem encontrada nas águas do rio Paraíba do Sul em 1717 tornou-se sinal materno para o povo brasileiro.',
      historyParagraphs: [
        'Em outubro de 1717, três pescadores — Domingos Garcia, João Alves '
            'e Filipe Pedroso — recolheram em suas redes, no rio Paraíba do '
            'Sul, primeiro o corpo e depois a cabeça de uma pequena imagem de '
            'Nossa Senhora da Conceição.',
        'Logo após o encontro, seguiu-se uma pesca abundante e a devoção '
            'cresceu em todo o país. Proclamada Rainha e Padroeira do Brasil, '
            'Aparecida reúne milhões de fiéis em oração e esperança.',
      ],
      prayerTitle: 'Consagração a Nossa Senhora Aparecida',
      prayer:
          'Ó Maria Santíssima, pelos méritos de nosso Senhor Jesus Cristo, '
          'em vossa querida imagem de Aparecida espalhais inúmeros benefícios '
          'sobre todo o Brasil. Guardai nossas famílias, protegei os '
          'pequenos e conduzi-nos sempre a Jesus. Amém.',
    ),
    '10-15': DailySaint(
      id: 'santa-teresa-de-avila',
      name: 'Santa Teresa de Jesus (Teresa de Ávila)',
      feastDate: '15 de outubro',
      title: 'Virgem e Doutora da Igreja · Memória',
      summary:
          'Mística espanhola que reformou o Carmelo e definiu a oração como trato de amizade com Deus.',
      historyParagraphs: [
        'Nascida em Ávila em 1515, Teresa entrou no Carmelo e, após profunda '
            'conversão interior, empreendeu a reforma da ordem com o apoio de '
            'São João da Cruz, fundando mosteiros de vida austera e alegre.',
        'Seus livros, como o "Castelo Interior", explicam com clareza e '
            'humor humano o caminho da oração como amizade íntima com Cristo.',
      ],
      prayerTitle: 'Oração de Santa Teresa de Ávila',
      prayer:
          'Nada te perturbe, nada te espante; tudo passa, Deus não muda. A '
          'paciência tudo alcança; quem a Deus tem, nada lhe falta: só Deus '
          'basta. Amém.',
    ),
    '10-18': DailySaint(
      id: 'sao-lucas-evangelista',
      name: 'São Lucas, Evangelista',
      feastDate: '18 de outubro',
      title: 'Festa · Evangelista da misericórdia',
      summary:
          'Médico e companheiro de São Paulo, autor do terceiro Evangelho e dos Atos dos Apóstolos.',
      historyParagraphs: [
        'Sírio de Antioquia e médico de profissão segundo a carta aos '
            'Colossenses, Lucas acompanhou Paulo nas viagens missionárias e '
            'permaneceu fiel ao seu lado até o fim.',
        'Em seu Evangelho e nos Atos dos Apóstolos, destacou a misericórdia '
            'de Jesus pelos pobres e pecadores, a alegria da oração e a ação '
            'do Espírito Santo na Igreja.',
      ],
      prayerTitle: 'Oração a São Lucas Evangelista',
      prayer:
          'Senhor nosso Deus, que escolhestes São Lucas para revelar na sua '
          'pregação e escritos o mistério do vosso amor pelos pobres, '
          'concedei-nos um coração solidário e agradecido pela vossa '
          'misericórdia. Amém.',
    ),
    '10-22': DailySaint(
      id: 'sao-joao-paulo-ii',
      name: 'São João Paulo II',
      feastDate: '22 de outubro',
      title: 'Papa · Memória',
      summary:
          'Pontífice que guiou a Igreja na passagem do milênio proclamando: "Não tenhais medo! Abri as portas a Cristo".',
      historyParagraphs: [
        'Karol Wojtyla nasceu na Polônia em 1920, atravessou o nazismo e o '
            'regime comunista e foi eleito Papa em 1978, tornando-se '
            'peregrino incansável do Evangelho pelos cinco continentes.',
        'Promoveu o Catecismo da Igreja Católica, as Jornadas Mundiais da '
            'Juventude e o diálogo fraterno entre os povos, testemunhando com '
            'coragem a fé mesmo na enfermidade.',
      ],
      prayerTitle: 'Oração a São João Paulo II',
      prayer:
          'São João Paulo II, que nos convidastes a abrir sem medo as portas '
          'a Cristo, alcançai-nos firmeza na fé, amor à juventude e às '
          'famílias, e total confiança na proteção maternal de Maria. Amém.',
    ),
    '10-25': DailySaint(
      id: 'frei-galvao',
      name: 'Santo Antônio de Sant’Ana Galvão (Frei Galvão)',
      feastDate: '25 de outubro',
      title: 'Presbítero · Primeiro santo nascido no Brasil',
      summary:
          'Franciscano paulista do século XVIII conhecido pela caridade, pela construção do Mosteiro da Luz e pela paz.',
      historyParagraphs: [
        'Nascido em Guaratinguetá em 1739, Antônio Galvão tornou-se frade '
            'franciscano e dedicou sua vida em São Paulo à confissão, ao '
            'aconselhamento espiritual e à fundação do Recolhimento de Nossa '
            'Senhora da Luz.',
        'Canonizado em 2007 no Brasil, ficou ligado às "pílulas de Frei '
            'Galvão", pequenos papéis com oração à Imaculada Conceição '
            'entregues com fé a quem pedia socorro a Deus.',
      ],
      prayerTitle: 'Oração a Frei Galvão',
      prayer:
          'Santo Antônio de Sant’Ana Galvão, homem de paz e caridade, que '
          'fostes instrumento da misericórdia de Deus no meio do povo, '
          'intercedei por nossas famílias e alcançai-nos confiança na '
          'vontade do Pai. Amém.',
    ),
    '11-01': DailySaint(
      id: 'todos-os-santos',
      name: 'Todos os Santos',
      feastDate: '1 de novembro',
      title: 'Solenidade · A multidão dos redimidos',
      summary:
          'A Igreja celebra todos os irmãos e irmãs, conhecidos e anônimos, que já contemplam Deus no céu.',
      historyParagraphs: [
        'Nesta solenidade, a Igreja dirige o olhar para a imensa multidão '
            'do Apocalipse — de todas as nações, línguas e povos — que viveu '
            'as Bem-Aventuranças e agora participa da alegria eterna.',
        'Mais do que admiração distante, a festa recorda que todos os '
            'batizados são chamados à santidade cotidiana na simplicidade da '
            'vida.',
      ],
      prayerTitle: 'Oração de Todos os Santos',
      prayer:
          'Deus eterno e todo-poderoso, que nos dais celebrar em uma única '
          'festa os méritos de todos os santos, concedei-nos, por tão '
          'numerosos intercessores, a graça da vossa misericórdia e a '
          'perseverança na caridade. Amém.',
    ),
    '11-03': DailySaint(
      id: 'sao-martinho-de-porres',
      name: 'São Martinho de Porres',
      feastDate: '3 de novembro',
      title: 'Religioso · Memória',
      summary:
          'Irmão dominicano de Lima que serviu enfermos e pobres com humildade extraordinária.',
      historyParagraphs: [
        'Nascido em Lima, Peru, em 1579, Martinho superou preconceitos de sua '
            'época e ingressou no convento dominicano como irmão cooperador, '
            'atuando como enfermeiro, barbeiro e distribuidor de esmolas.',
        'Atendia a todos sem distinção, fundou um orfanato e unia o cuidado '
            'pelos doentes a uma vida profunda de oração e penitência.',
      ],
      prayerTitle: 'Oração a São Martinho de Porres',
      prayer:
          'São Martinho de Porres, servidor humilde dos pobres e dos doentes, '
          'alcançai-nos um coração livre de preconceitos, alegre nas tarefas '
          'simples e pronto para amar a todos como irmãos. Amém.',
    ),
    '11-17': DailySaint(
      id: 'santa-isabel-da-hungria',
      name: 'Santa Isabel da Hungria',
      feastDate: '17 de novembro',
      title: 'Religiosa · Memória',
      summary:
          'Princesa medieval que colocou sua coroa e seus bens a serviço dos pobres e enfermos.',
      historyParagraphs: [
        'Filha do rei da Hungria, nascida em 1207, Isabel casou-se jovem na '
            'Turíngia e viveu um matrimônio feliz, marcado pela compaixão '
            'concreta pelos famintos e doentes da região.',
        'Após enviuvar, abraçou a pobreza da Ordem Terceira Franciscana e '
            'dedicou os últimos anos em Marburgo a um hospital por ela '
            'fundado.',
      ],
      prayerTitle: 'Oração a Santa Isabel da Hungria',
      prayer:
          'Ó Deus, que destes a Santa Isabel da Hungria reconhecer e venerar '
          'o próprio Cristo nos pobres, concedei-nos servir com caridade '
          'generosa todos os que sofrem. Amém.',
    ),
    '11-22': DailySaint(
      id: 'santa-cecilia',
      name: 'Santa Cecília',
      feastDate: '22 de novembro',
      title: 'Virgem e Mártir · Padroeira dos músicos',
      summary:
          'Mártir romana dos primeiros séculos cujo coração cantava louvores a Deus mesmo na provação.',
      historyParagraphs: [
        'Venerada em Roma desde os séculos iniciais do cristianismo, Cecília '
            'deu nome a uma das mais antigas basílicas de Trastevere e figura '
            'entre as mártires lembradas no Cânon Romano.',
        'Segundo os relatos antigos, enquanto os instrumentos soavam no dia '
            'de suas núpcias, ela cantava interiormente só para Deus, tornando-se '
            'padroeira da música sacra.',
      ],
      prayerTitle: 'Oração a Santa Cecília',
      prayer:
          'Santa Cecília, virgem e mártir, que fizestes de toda a vossa vida '
          'um cântico de amor a Cristo, ensinai-nos a louvar a Deus com '
          'alegria, pureza de coração e fidelidade até o fim. Amém.',
    ),
    '11-25': DailySaint(
      id: 'santa-catarina-de-alexandria',
      name: 'Santa Catarina de Alexandria',
      feastDate: '25 de novembro',
      title: 'Virgem e Mártir · Memória',
      summary:
          'Mártir cristã lembrada pela sabedoria com que defendeu a fé diante dos filósofos.',
      historyParagraphs: [
        'Segundo a antiga tradição cristã do Oriente, Catarina era uma '
            'jovem culta de Alexandria no início do século IV que confessou '
            'abertamente a fé cristã diante do imperador Maximino.',
        'Admirada pela clareza de seu raciocínio e fortaleza no martírio, '
            'tornou-se padroeira dos estudantes e pensadores cristãos.',
      ],
      prayerTitle: 'Oração a Santa Catarina de Alexandria',
      prayer:
          'Deus eterno, que fortalecestes Santa Catarina de Alexandria com '
          'sabedoria e coragem, iluminai nossa mente na busca da verdade e '
          'fortalecei nossa fé no testemunho diário. Amém.',
    ),
    '11-26': DailySaint(
      id: 'sao-leonardo-de-porto-mauricio',
      name: 'São Leonardo de Porto Maurício',
      feastDate: '26 de novembro',
      title: 'Presbítero franciscano · Propagador da Via-Sacra',
      summary:
          'Missionário italiano do século XVIII que difundiu a devoção da Via-Sacra pelas paróquias e em Roma.',
      historyParagraphs: [
        'Nascido em Porto Maurício em 1676, Leonardo ingressou entre os '
            'franciscanos e percorreu durante mais de quarenta anos cidades e '
            'aldeias da Itália pregando missões populares.',
        'Para manter viva a memória da Paixão de Cristo entre o povo, '
            'implantou centenas de estações da Via-Sacra, inclusive no Coliseu '
            'de Roma.',
      ],
      prayerTitle: 'Oração a São Leonardo de Porto Maurício',
      prayer:
          'Senhor Jesus, que suscitastes em São Leonardo ardor missionário '
          'pelo mistério da vossa Cruz, ensinai-nos a meditar na vossa Paixão '
          'e a renovar diariamente nossa conversão. Amém.',
    ),
    '11-27': DailySaint(
      id: 'nossa-senhora-das-gracas',
      name: 'Nossa Senhora das Graças',
      feastDate: '27 de novembro',
      title: 'Memória · Medalha Milagrosa',
      summary:
          'Manifestação da Virgem Maria a Santa Catarina Labouré em Paris, em 1830, sinal de proteção maternal.',
      historyParagraphs: [
        'Em 27 de novembro de 1830, na capela das Filhas da Caridade em '
            'Paris, a Virgem Maria apareceu a Santa Catarina Labouré com raios '
            'de graça partindo de suas mãos em direção à terra.',
        'Da visão nasceu a conhecida Medalha Milagrosa, acompanhada da '
            'jaculatória que atravessou gerações: "Ó Maria concebida sem '
            'pecado, rogai por nós que recorremos a vós".',
      ],
      prayerTitle: 'Oração a Nossa Senhora das Graças',
      prayer:
          'Ó Maria concebida sem pecado, rogai por nós que recorremos a vós! '
          'Derramai sobre nossas vidas as graças do vosso Filho Jesus e '
          'guardai nossas famílias em vossa proteção maternal. Amém.',
    ),
    '11-28': DailySaint(
      id: 'santa-catarina-laboure',
      name: 'Santa Catarina Labouré',
      feastDate: '28 de novembro',
      title: 'Virgem · Filha da Caridade',
      summary:
          'Religiosa francesa que guardou humildemente o segredo das aparições de 1830 servindo aos idosos.',
      historyParagraphs: [
        'Nascida na Borgonha em 1806, Catarina Labouré ingressou nas Filhas '
            'da Caridade de São Vicente de Paulo e foi agraciada com as '
            'aparições da Medalha Milagrosa em Paris.',
        'Durante mais de quarenta anos serviu discretamente aos idosos '
            'pobres no asilo de Enghien sem buscar reconhecimento humano, '
            'revelando sua identidade apenas às vésperas da morte.',
      ],
      prayerTitle: 'Oração a Santa Catarina Labouré',
      prayer:
          'Santa Catarina Labouré, que servistes os idosos e humildes em '
          'silêncio e devoção filial a Maria, ensinai-nos a viver a fé sem '
          'ostentação, com alegria e caridade. Amém.',
    ),
    '11-29': DailySaint(
      id: 'sao-saturnino-de-toulouse',
      name: 'São Saturnino de Toulouse',
      feastDate: '29 de novembro',
      title: 'Bispo e Mártir',
      summary:
          'Primeiro bispo de Toulouse no século III, evangelizador do sul da Gália e mártir de Cristo.',
      historyParagraphs: [
        'Enviado de Roma à Gália por volta da metade do século III, '
            'Saturnino estabeleceu a comunidade cristã de Toulouse, atraindo '
            'muitos pagãos pelo testemunho sereno e pela caridade.',
        'Preso por recusar oferecer sacrifícios aos ídolos do Capitólio '
            'local, permaneceu fiel a Cristo até o martírio por volta de 250.',
      ],
      prayerTitle: 'Oração a São Saturnino',
      prayer:
          'Senhor Deus, que sustentastes São Saturnino no anúncio corajoso do '
          'Evangelho, dai-nos firmeza na fé e serenidade diante das '
          'contrariedades deste tempo. Amém.',
    ),
    '11-30': DailySaint(
      id: 'santo-andre-apostolo',
      name: 'Santo André, Apóstolo',
      feastDate: '30 de novembro',
      title: 'Festa · Primeiro chamado por Jesus',
      summary:
          'Pescador de Betsaida, irmão de São Pedro e o primeiro discípulo a seguir Jesus e conduzir outros a Ele.',
      historyParagraphs: [
        'Natural de Betsaida e pescador no mar da Galileia, André era '
            'discípulo de João Batista quando ouviu o Precursor apontar Jesus '
            'como o Cordeiro de Deus. Após passar a tarde com o Mestre, '
            'correu a chamar seu irmão Simão Pedro dizendo: "Encontramos o '
            'Messias".',
        'Nos Evangelhos, André aparece sempre como ponte discreta que '
            'aproxima as pessoas de Cristo — seja apresentando o menino com '
            'os cinco pães e dois peixes, seja levando os gregos até Jesus.',
        'Segundo a tradição antiga, após Pentecostes evangelizou regiões '
            'ao redor do mar Negro e a Grécia, sofrendo o martírio em Patras '
            'em uma cruz em forma de X.',
      ],
      prayerTitle: 'Oração a Santo André, Apóstolo',
      prayer:
          'Senhor, Deus de poder, nós vos suplicamos humildemente que, assim '
          'como o apóstolo Santo André foi exímio pregador e guia da vossa '
          'Igreja, seja também, junto de vós, nosso constante intercessor. '
          'Alcançai-nos prontidão para seguir a Jesus e coragem para '
          'conduzir nossos irmãos ao encontro dele. Por Cristo, nosso Senhor. '
          'Amém.',
    ),
    '12-01': DailySaint(
      id: 'sao-carlos-de-foucauld',
      name: 'São Carlos de Foucauld',
      feastDate: '1 de dezembro',
      title: 'Presbítero · Irmão universal no deserto',
      summary:
          'Ex-oficial francês que se converteu profundamente e viveu entre os tuaregues do Saara como irmão de todos.',
      historyParagraphs: [
        'Depois de uma juventude afastada da fé, Carlos de Foucauld reencontrou '
            'a Deus em 1886 e procurou imitar a vida oculta de Jesus em Nazaré.',
        'Ordenado sacerdote, partiu para o deserto do Saara, em Tamanrasset, '
            'onde viveu em oração diante do Santíssimo Sacramento e acolheu a '
            'todos com amizade evangélica até seu assassinato em 1916.',
      ],
      prayerTitle: 'Oração de abandono (São Carlos de Foucauld)',
      prayer:
          'Meu Pai, eu me abandono a vós, fazei de mim o que quiserdes. '
          'O que quer que façais de mim, eu vos agradeço. Estou pronto para '
          'tudo, tudo aceito, contanto que a vossa vontade se faça em mim e '
          'em todas as vossas criaturas. Amém.',
    ),
    '12-02': DailySaint(
      id: 'santa-bibiana',
      name: 'Santa Bibiana',
      feastDate: '2 de dezembro',
      title: 'Virgem e Mártir',
      summary:
          'Mártir romana do século IV venerada no Esquilino por sua fidelidade inabalável a Cristo.',
      historyParagraphs: [
        'Nascida em família cristã de Roma no século IV, Bibiana enfrentou '
            'a perda dos pais e da irmã durante a perseguição sob o imperador '
            'Juliano.',
        'Recusando abandonar a fé cristã mesmo diante de ameaças e pressões, '
            'entregou sua vida por Cristo e foi sepultada no bairro onde '
            'hoje se ergue a igreja a ela dedicada.',
      ],
      prayerTitle: 'Oração a Santa Bibiana',
      prayer:
          'Ó Deus, que destes a Santa Bibiana firmeza na hora da provação, '
          'conservai em nós a fidelidade ao batismo e a esperança na vida '
          'eterna que não passa. Amém.',
    ),
    '12-03': DailySaint(
      id: 'sao-francisco-xavier',
      name: 'São Francisco Xavier',
      feastDate: '3 de dezembro',
      title: 'Presbítero · Padroeiro das missões',
      summary:
          'Companheiro de Santo Inácio de Loyola que levou o Evangelho da Índia até o Japão no século XVI.',
      historyParagraphs: [
        'Nascido em Navarra em 1506, Francisco Xavier encontrou Santo Inácio '
            'em Paris e tornou-se um dos primeiros sete jesuítas, partindo '
            'para o Oriente em 1541.',
        'Com zelo incansável, anunciou Cristo em Goa, nas Molucas e no '
            'Japão, batizando milhares de pessoas e morrendo na ilha de '
            'Sancião, às portas da China, em 1552.',
      ],
      prayerTitle: 'Oração a São Francisco Xavier',
      prayer:
          'Ó Deus, que pela pregação de São Francisco Xavier conquistastes '
          'tantos povos para a vossa Igreja, acendei nos fiéis o mesmo ardor '
          'missionário para que o mundo inteiro conheça o vosso amor. Amém.',
    ),
    '12-04': DailySaint(
      id: 'sao-joao-damasceno',
      name: 'São João Damasceno',
      feastDate: '4 de dezembro',
      title: 'Presbítero e Doutor da Igreja',
      summary:
          'Monge e teólogo sírio do século VIII que defendeu o culto das imagens sagradas pela Encarnação.',
      historyParagraphs: [
        'Educado em Damasco e depois monge no mosteiro de São Sabas, perto '
            'de Jerusalém, João escreveu tratados fundamentais defendendo a '
            'legitimidade dos ícones cristãos contra o iconoclasmo.',
        'Argumentou que, tendo Deus assumido rosto humano em Jesus Cristo, '
            'a matéria foi dignificada para representar a beleza da salvação.',
      ],
      prayerTitle: 'Oração a São João Damasceno',
      prayer:
          'Senhor, que iluminastes São João Damasceno para defender a fé na '
          'Encarnação do vosso Filho, dai-nos contemplar a beleza da vossa '
          'presença e confessar a verdade com sabedoria. Amém.',
    ),
    '12-05': DailySaint(
      id: 'sao-sabas',
      name: 'São Sabas, Abade',
      feastDate: '5 de dezembro',
      title: 'Abade · Patriarca dos monges da Palestina',
      summary:
          'Monge do deserto da Judeia nos séculos V–VI que fundou o famoso mosteiro de Mar Saba.',
      historyParagraphs: [
        'Nascido na Capadócia em 439, Sabas estabeleceu-se ainda jovem no '
            'deserto entre Jerusalém e o mar Morto, reunindo centenas de '
            'eremitas em uma vida de silêncio, hospitalidade e oração.',
        'Defendeu com firmeza a fé do Concílio de Calcedônia e legou regras '
            'litúrgicas que influenciaram profundamente a oração das Igrejas '
            'do Oriente.',
      ],
      prayerTitle: 'Oração a São Sabas',
      prayer:
          'Ó Deus, que chamastes São Sabas a buscar o vosso Reino na oração e '
          'na simplicidade do deserto, ensinai-nos a reservar momentos de '
          'silêncio para escutar a vossa voz. Amém.',
    ),
    '12-06': DailySaint(
      id: 'sao-nicolau-de-mira',
      name: 'São Nicolau de Mira',
      feastDate: '6 de dezembro',
      title: 'Bispo · Pai dos necessitados',
      summary:
          'Bispo do século IV famoso pela generosidade discreta para com as crianças e as famílias pobres.',
      historyParagraphs: [
        'Bispo de Mira, na atual Turquia, no século IV, Nicolau destacou-se '
            'pela defesa da ortodoxia cristã e pela prática silenciosa da '
            'esmola, socorrendo famílias em segredo para preservar sua '
            'dignidade.',
        'Sua bondade para com os pequenos atravessou os séculos como sinal '
            'da caridade cristã que se antecipa às necessidades do próximo.',
      ],
      prayerTitle: 'Oração a São Nicolau',
      prayer:
          'São Nicolau, amigo dos pequenos e protetor das famílias, que '
          'repartistes vossos bens com humildade e discrição, alcançai-nos '
          'um coração generoso para partilhar o que recebemos de Deus. Amém.',
    ),
    '12-07': DailySaint(
      id: 'santo-ambrosio',
      name: 'Santo Ambrósio',
      feastDate: '7 de dezembro',
      title: 'Bispo e Doutor da Igreja · Memória',
      summary:
          'Governador romano aclamado bispo de Milão pelo povo e pai espiritual na fé de Santo Agostinho.',
      historyParagraphs: [
        'Eleito bispo de Milão em 374 enquanto ainda era catecúmeno, Ambrósio '
            'entregou-se ao estudo das Escrituras, compôs hinos litúrgicos e '
            'defendeu com coragem a liberdade da Igreja diante dos poderosos.',
        'Sua pregação comoveu Santo Agostinho e o conduziu ao batismo na '
            'Vigília Pascal de 387.',
      ],
      prayerTitle: 'Oração a Santo Ambrósio',
      prayer:
          'Ó Deus, que fizestes de Santo Ambrósio um mestre intrépido da fé '
          'e pastor zeloso do vosso povo, suscitai em nós coragem para '
          'defender a verdade com caridade e amor à liturgia. Amém.',
    ),
    '12-08': DailySaint(
      id: 'imaculada-conceicao',
      name: 'Imaculada Conceição da Virgem Maria',
      feastDate: '8 de dezembro',
      title: 'Solenidade · Cheia de graça',
      summary:
          'Maria foi preservada do pecado original desde o primeiro instante de sua conceição em vista de Cristo.',
      historyParagraphs: [
        'Preparada por Deus para ser a Mãe do Salvador, a Virgem Maria '
            'recebeu desde o início da sua existência a plenitude da graça, '
            'como saudou o anjo Gabriel em Nazaré.',
        'Proclamada solenemente como dogma em 1854 pelo Papa Pio IX, esta '
            'festa do Advento alegra a Igreja mostrando o fruto mais belo da '
            'redenção de Cristo.',
      ],
      prayerTitle: 'Oração à Imaculada Conceição',
      prayer:
          'Ó Deus, que pela Imaculada Conceição da Virgem preparastes para '
          'vosso Filho uma morada digna, purificai também o nosso coração '
          'para que possamos acolher o Senhor que vem. Amém.',
    ),
    '12-09': DailySaint(
      id: 'sao-juan-diego',
      name: 'São Juan Diego Cuauhtlatoatzin',
      feastDate: '9 de dezembro',
      title: 'Vidente de Nossa Senhora de Guadalupe',
      summary:
          'Indígena mexicano do século XVI escolhido por Maria para levar sua mensagem de ternura ao povo.',
      historyParagraphs: [
        'Nascido por volta de 1474 e um dos primeiros indígenas batizados no '
            'México, Juan Diego caminhava pela colina do Tepeyac em dezembro de '
            '1531 quando Nossa Senhora lhe pediu que se construísse ali uma '
            'casa de oração.',
        'Em sua humilde tilma imprimiu-se milagrosamente a imagem da Virgem '
            'de Guadalupe, sinal de reconciliação e acolhida para todo o '
            'continente.',
      ],
      prayerTitle: 'Oração a São Juan Diego',
      prayer:
          'São Juan Diego, mensageiro humilde de Nossa Senhora de Guadalupe, '
          'ensinai-nos a confiar na ternura maternal de Maria e a viver a fé '
          'com simplicidade e fidelidade. Amém.',
    ),
    '12-10': DailySaint(
      id: 'nossa-senhora-de-loreto',
      name: 'Nossa Senhora de Loreto',
      feastDate: '10 de dezembro',
      title: 'Memória · A Santa Casa de Nazaré',
      summary:
          'Recordação da humilde casa onde Maria acolheu a Anunciação e Jesus cresceu em família.',
      historyParagraphs: [
        'O Santuário de Loreto, na Itália, conserva a memória venerável da '
            'casa de Nazaré onde o Verbo se fez carne e viveu os anos ocultos '
            'ao lado de Maria e José.',
        'Esta memória convida as famílias cristãs a fazer de seus lares '
            'pequenas igrejas domésticas de oração, acolhida e paz.',
      ],
      prayerTitle: 'Oração a Nossa Senhora de Loreto',
      prayer:
          'Senhor, que santificastes a casa de Nazaré pela presença de Jesus, '
          'Maria e José, abençoai os nossos lares e acompanhai todos os que '
          'viajam pelos caminhos deste mundo. Amém.',
    ),
    '12-11': DailySaint(
      id: 'sao-damaso-i',
      name: 'São Dâmaso I',
      feastDate: '11 de dezembro',
      title: 'Papa · Guardião dos mártires e das Escrituras',
      summary:
          'Pontífice do século IV que confiou a São Jerônimo a tradução latina da Bíblia e honrou os mártires.',
      historyParagraphs: [
        'Eleito Papa em 366, Dâmaso cuidou das catacumbas romanas compondo '
            'inscrições poéticas em memória dos primeiros mártires cristãos.',
        'Encorajou São Jerônimo a revisar e traduzir as Sagradas Escrituras '
            'para o latim, consolidando a unidade da fé na Igreja do século IV.',
      ],
      prayerTitle: 'Oração a São Dâmaso I',
      prayer:
          'Ó Deus, que inspirastes o Papa São Dâmaso a zelar pela memória dos '
          'mártires e pela fidelidade às Escrituras, renovai em nós o amor à '
          'Palavra viva de Cristo. Amém.',
    ),
    '12-12': DailySaint(
      id: 'nossa-senhora-de-guadalupe',
      name: 'Nossa Senhora de Guadalupe',
      feastDate: '12 de dezembro',
      title: 'Festa · Padroeira da América Latina',
      summary:
          'A Virgem Morena do Tepeyac que disse a Juan Diego: "Não estou eu aqui, que sou tua mãe?".',
      historyParagraphs: [
        'Em dezembro de 1531, Nossa Senhora apareceu a São Juan Diego na '
            'colina do Tepeyac, no México, falando-lhe com ternura em sua '
            'língua nativa e deixando sua imagem gravada na tilma do vidente.',
        'Reconhecida como Imperatriz das Américas e Padroeira da América '
            'Latina, Guadalupe recorda que Deus olha com predileção para os '
            'pequenos e oprimidos.',
      ],
      prayerTitle: 'Oração a Nossa Senhora de Guadalupe',
      prayer:
          'Nossa Senhora de Guadalupe, Mãe de todos os povos da América '
          'Latina, ouvi nossas súplicas e repetide em nosso coração vossa '
          'promessa de consolo: que não nos assustem as dores, porque vós '
          'sois nossa Mãe. Amém.',
    ),
    '12-13': DailySaint(
      id: 'santa-luzia',
      name: 'Santa Luzia',
      feastDate: '13 de dezembro',
      title: 'Virgem e Mártir · Memória',
      summary:
          'Mártir de Siracusa cujo nome evoca a luz, venerada como protetora da visão espiritual e física.',
      historyParagraphs: [
        'Jovem cristã de Siracusa, na Sicília, Luzia distribuiu seus bens '
            'aos pobres depois de rezar junto ao túmulo de Santa Águeda pela '
            'cura de sua mãe.',
        'Denunciada durante a perseguição de Diocleciano por volta de 304, '
            'testemunhou com firmeza que o corpo do cristão é templo do '
            'Espírito Santo.',
      ],
      prayerTitle: 'Oração a Santa Luzia',
      prayer:
          'Santa Luzia, que preferistes a luz da fé às trevas deste mundo, '
          'protegei os nossos olhos corporais e iluminai nosso olhar interior '
          'para enxergar a Deus em todas as coisas. Amém.',
    ),
    '12-14': DailySaint(
      id: 'sao-joao-da-cruz',
      name: 'São João da Cruz',
      feastDate: '14 de dezembro',
      title: 'Presbítero e Doutor da Igreja · Memória',
      summary:
          'Poeta e místico carmelita que ajudou Santa Teresa na reforma do Carmelo e cantou a união com Deus.',
      historyParagraphs: [
        'Nascido na Espanha em 1542, João entrou no Carmelo e acolheu o '
            'convite de Santa Teresa de Ávila para renovar o ramo masculino da '
            'ordem, enfrentando incompreensões e prisão.',
        'Durante a noite escura do cárcere em Toledo compôs alguns dos mais '
            'belos poemas místicos da língua espanhola, ensinando que "no '
            'entardecer da vida seremos julgados pelo amor".',
      ],
      prayerTitle: 'Oração a São João da Cruz',
      prayer:
          'Ó Deus, que fizestes de São João da Cruz um mestre admirável do '
          'despojamento e da contemplação, guiai-nos mesmo nas noites da '
          'vida para que cresçamos no amor puro a vós. Amém.',
    ),
    '12-15': DailySaint(
      id: 'santa-virginia-centurione',
      name: 'Santa Virgínia Centurione Bracelli',
      feastDate: '15 de dezembro',
      title: 'Viúva · Mãe dos pobres de Gênova',
      summary:
          'Aristocrata italiana do século XVII que transformou sua vida viúva em abrigo para órfãos e doentes.',
      historyParagraphs: [
        'Casada jovem contra sua inclinação inicial e viúva aos vinte anos '
            'em Gênova, Virgínia recusou novas propostas de casamento para '
            'consagrar-se ao serviço dos pobres e abandonados.',
        'Durante a peste e a fome de 1629 abriu sua casa e fundou '
            'institutos que deram origem às Irmãs de Nossa Senhora do Refúgio '
            'no Monte Calvário.',
      ],
      prayerTitle: 'Oração a Santa Virgínia Centurione',
      prayer:
          'Senhor, que ensinastes Santa Virgínia a encontrar no serviço aos '
          'desamparados a alegria do Evangelho, abri nossos olhos e mãos '
          'para acolher quem precisa do nosso auxílio. Amém.',
    ),
    '12-16': DailySaint(
      id: 'santa-adelaide',
      name: 'Santa Adelaide',
      feastDate: '16 de dezembro',
      title: 'Imperatriz · Artífice de reconciliação',
      summary:
          'Soberana do século X que usou sua autoridade para socorrer os pobres e promover a paz cristã.',
      historyParagraphs: [
        'Nascida na Borgonha por volta de 931, Adelaide enfrentou intrigas '
            'políticas e prisão após ficar viúva na Itália antes de unir-se ao '
            'imperador Otão I.',
        'Nos últimos anos dedicou-se à fundação de mosteiros, à ajuda aos '
            'necessitados e à reconciliação familiar e civil com notável '
            'mansidão.',
      ],
      prayerTitle: 'Oração a Santa Adelaide',
      prayer:
          'Ó Deus, que destes a Santa Adelaide humildade nas honras e '
          'compaixão pelos humildes, concedei-nos usar toda responsabilidade '
          'que nos confiais para construir a paz. Amém.',
    ),
    '12-17': DailySaint(
      id: 'sao-lazaro-de-betania',
      name: 'São Lázaro de Betânia',
      feastDate: '17 de dezembro',
      title: 'Amigo de Jesus · Irmão de Marta e Maria',
      summary:
          'Aquele a quem Jesus amava e chamou para fora do túmulo, sinal da vitória sobre a morte.',
      historyParagraphs: [
        'Com suas irmãs Marta e Maria, Lázaro acolhia Jesus na aldeia de '
            'Betânia, perto de Jerusalém, oferecendo-lhe amizade serena e '
            'hospitalidade.',
        'Ao ressuscitá-lo depois de quatro dias no sepulcro, Cristo revelou '
            'ser a Ressurreição e a Vida para todos os que nele creem.',
      ],
      prayerTitle: 'Oração com São Lázaro',
      prayer:
          'Senhor Jesus, amigo fiel de Lázaro, Marta e Maria, visitai nossas '
          'casas, enxugai as lágrimas dos que sofrem e chamai nossos '
          'corações para uma vida nova na vossa graça. Amém.',
    ),
    '12-18': DailySaint(
      id: 'sao-malaquias-profeta',
      name: 'São Malaquias, Profeta',
      feastDate: '18 de dezembro',
      title: 'Profeta do Antigo Testamento',
      summary:
          'Último dos profetas menores, que anunciou o culto puro oferecido a Deus entre todas as nações.',
      historyParagraphs: [
        'Atuando em Jerusalém após a reconstrução do Templo no século V a.C., '
            'Malaquias exortou sacerdotes e fiéis à sinceridade do coração e '
            'à fidelidade à aliança.',
        'Proclamou que do nascer ao pôr do sol o nome do Senhor seria '
            'engrandecido com uma oblação pura em toda a terra, lida pelos '
            'cristãos como figura da Eucaristia.',
      ],
      prayerTitle: 'Oração no espírito dos profetas',
      prayer:
          'Senhor dos exércitos, que pela voz dos profetas preparastes a '
          'vinda do vosso Messias, purificai nosso culto e tornai sincera a '
          'nossa fidelidade à vossa aliança. Amém.',
    ),
    '12-19': DailySaint(
      id: 'beato-urbano-v',
      name: 'Beato Urbano V',
      feastDate: '19 de dezembro',
      title: 'Papa · Reformador beneditino',
      summary:
          'Monge beneditino eleito Papa no século XIV que viveu com austeridade e promoveu os estudos.',
      historyParagraphs: [
        'Guilherme de Grimoard foi eleito Papa em 1362 em Avinhão, mantendo '
            'os hábitos simples de monge beneditino e dedicando recursos às '
            'universidades e às obras de caridade.',
        'Tentou restabelecer a residência papal em Roma e incentivou a '
            'renovação moral do clero com espírito pacífico.',
      ],
      prayerTitle: 'Oração pelo Beato Urbano V',
      prayer:
          'Ó Deus, que destes ao Beato Urbano V amor à simplicidade monástica '
          'e zelo pela unidade da Igreja, concedei aos pastores e fiéis '
          'sabedoria e desapego dos bens terrenos. Amém.',
    ),
    '12-20': DailySaint(
      id: 'sao-domingos-de-silos',
      name: 'São Domingos de Silos',
      feastDate: '20 de dezembro',
      title: 'Abade · Libertador dos cativos',
      summary:
          'Abade espanhol do século XI que renovou o mosteiro de Silos e socorreu cristãos prisioneiros.',
      historyParagraphs: [
        'Natural de La Rioja, Domingos abraçou a vida monástica beneditina '
            'e assumiu em 1041 o mosteiro de São Sebastião de Silos, '
            'transformando-o em centro de oração, cultura e caridade.',
        'Ficou conhecido por resgatar prisioneiros e acolher todos os que '
            'batiam às portas do mosteiro em tempos de conflito.',
      ],
      prayerTitle: 'Oração a São Domingos de Silos',
      prayer:
          'Senhor, que tornastes São Domingos de Silos amparo dos cativos e '
          'mestre de vida orante, libertai os corações oprimidos e ensinai-nos '
          'a hospitalidade fraterna. Amém.',
    ),
    '12-21': DailySaint(
      id: 'sao-pedro-canisio',
      name: 'São Pedro Canísio',
      feastDate: '21 de dezembro',
      title: 'Presbítero e Doutor da Igreja',
      summary:
          'Primeiro jesuíta holandês, autor de catecismos claros que consolidaram a fé na Europa Central.',
      historyParagraphs: [
        'Nascido em Nimega em 1521, Pedro Canísio ingressou na Companhia de '
            'Jesus e atuou incansavelmente na Alemanha, Áustria e Suíça '
            'fundando colégios e pregando com mansidão.',
        'Redigiu catecismos em linguagem acessível para jovens e famílias, '
            'convencido de que a renovação da Igreja passa pelo ensino claro '
            'da fé.',
      ],
      prayerTitle: 'Oração a São Pedro Canísio',
      prayer:
          'Ó Deus, que dotastes São Pedro Canísio de sabedoria e mansidão '
          'para ensinar a vossa doutrina, ajudai-nos a conhecer mais '
          'profundamente a fé e a anunciá-la com caridade. Amém.',
    ),
    '12-22': DailySaint(
      id: 'santa-francisca-xavier-cabrini',
      name: 'Santa Francisca Xavier Cabrini',
      feastDate: '22 de dezembro',
      title: 'Virgem · Padroeira dos migrantes',
      summary:
          'Religiosa italiana que atravessou oceanos para fundar escolas, orfanatos e hospitais para imigrantes.',
      historyParagraphs: [
        'Nascida na Lombardia em 1850, Madre Cabrini fundou as Missionárias '
            'do Sagrado Coração e, orientada pelo Papa Leão XIII, partiu para '
            'as Américas em 1889.',
        'Apesar da saúde frágil, organizou dezenas de obras educativas e '
            'sociais nos Estados Unidos, na América do Sul e na Europa, '
            'tornando-se sinal de acolhida aos imigrantes.',
      ],
      prayerTitle: 'Oração a Santa Francisca Cabrini',
      prayer:
          'Santa Francisca Cabrini, mãe e protetora dos migrantes, alcançai '
          'hospitalidade, dignidade e proteção a todos os que deixam sua '
          'terra em busca de vida e paz. Amém.',
    ),
    '12-23': DailySaint(
      id: 'sao-joao-cancio',
      name: 'São João Câncio',
      feastDate: '23 de dezembro',
      title: 'Presbítero · Professor e amigo dos pobres',
      summary:
          'Sacerdote e teólogo polonês do século XV que partilhava seu próprio manto e alimento com os necessitados.',
      historyParagraphs: [
        'Nascido em Kety em 1390, João Câncio lecionou durante muitos anos na '
            'Universidade de Cracóvia, ensinando seus alunos a unir ciência e '
            'caridade cristã.',
        'Guardava para si apenas o estritamente necessário, distribuindo o '
            'restante de seu salário e de suas roupas aos estudantes pobres e '
            'mendigos da cidade.',
      ],
      prayerTitle: 'Oração a São João Câncio',
      prayer:
          'Ó Deus, que destes a São João Câncio saber unir o estudo das '
          'coisas divinas ao amor concreto aos pobres, ensinai-nos a partilhar '
          'com alegria aquilo que de vós recebemos. Amém.',
    ),
    '12-24': DailySaint(
      id: 'vigilia-do-natal-antepassados',
      name: 'Santos Antepassados de Jesus',
      feastDate: '24 de dezembro',
      title: 'Vigília do Natal · Espera do Salvador',
      summary:
          'Na véspera do Natal, a Igreja recorda as gerações que esperaram em fé o nascimento do Messias.',
      historyParagraphs: [
        'De Abraão e Davi até São José e a Virgem Maria, a história da '
            'salvação foi tecida por homens e mulheres que guardaram a '
            'promessa de Deus mesmo em tempos difíceis.',
        'Na vigília de Belém, toda a esperança de Israel encontra resposta '
            'no Menino envolto em faixas e deitado numa manjedoura.',
      ],
      prayerTitle: 'Oração da Vigília de Natal',
      prayer:
          'Vinde, Senhor Jesus! Enquanto aguardamos a alegre festa do vosso '
          'Natal, preparai nossos corações na vigilância, na paz e na '
          'acolhida aos mais simples. Amém.',
    ),
    '12-25': DailySaint(
      id: 'natal-do-senhor',
      name: 'Natividade de Nosso Senhor Jesus Cristo',
      feastDate: '25 de dezembro',
      title: 'Solenidade do Natal · O Verbo se fez carne',
      summary:
          'Deus entra na história humana como criança em Belém para trazer luz, paz e salvação.',
      historyParagraphs: [
        'No silêncio da noite de Belém, cumprindo as profecias das '
            'Escrituras, Maria deu à luz seu filho primogênito e os anjos '
            'anunciaram aos pastores a grande alegria de um Salvador nascido '
            'para todo o povo.',
        'O Natal lembra que o amor de Deus se faz próximo, humilde e '
            'acessível a todos, convidando a Igreja a irradiar misericórdia '
            'e esperança.',
      ],
      prayerTitle: 'Oração do Natal',
      prayer:
          'Menino Jesus, Príncipe da Paz, que na humildade de Belém '
          'revelastes o amor infinito do Pai, nascei novamente em nossos '
          'corações e abençoai nossas famílias com a vossa luz. Amém.',
    ),
    '12-26': DailySaint(
      id: 'santo-estevao',
      name: 'Santo Estêvão, Protomártir',
      feastDate: '26 de dezembro',
      title: 'Festa · Primeiro mártir da Igreja',
      summary:
          'Um dos sete diáconos de Jerusalém que morreu perdoando seus algozes, à semelhança de Cristo.',
      historyParagraphs: [
        'Escolhido pelos apóstolos para o serviço da caridade na comunidade '
            'de Jerusalém, Estêvão era homem cheio de fé e do Espírito Santo, '
            'anunciando Cristo com sabedoria.',
        'Apedrejado fora da cidade, contemplou os céus abertos e rezou '
            'pelos que o matavam, sendo sua morte testemunhada pelo jovem '
            'Saulo.',
      ],
      prayerTitle: 'Oração a Santo Estêvão',
      prayer:
          'Senhor, que ensinastes Santo Estêvão a amar e perdoar até os seus '
          'perseguidores, concedei-nos um coração manso para responder ao '
          'mal com o bem e testemunhar a vossa paz. Amém.',
    ),
    '12-27': DailySaint(
      id: 'sao-joao-evangelista',
      name: 'São João, Apóstolo e Evangelista',
      feastDate: '27 de dezembro',
      title: 'Festa · O discípulo amado',
      summary:
          'Apóstolo que permaneceu aos pés da cruz, acolheu Maria como mãe e proclamou: "Deus é amor".',
      historyParagraphs: [
        'Irmão de São Tiago e pescador da Galileia, João acompanhou Jesus '
            'nos momentos mais íntimos do seu ministério e permaneceu junto à '
            'cruz ao lado de Nossa Senhora.',
        'A sua tradição pertencem o quarto Evangelho e as Cartas de São '
            'João, que anunciam com profundidade a vida eterna e o mandamento '
            'novo do amor fraterno.',
      ],
      prayerTitle: 'Oração a São João Evangelista',
      prayer:
          'Ó Deus, que pelo vosso apóstolo São João nos revelastes os '
          'segredos do Verbo encarnado, iluminai nossa mente para compreender '
          'a Escritura e permanecer no vosso amor. Amém.',
    ),
    '12-28': DailySaint(
      id: 'santos-inocentes',
      name: 'Santos Inocentes',
      feastDate: '28 de dezembro',
      title: 'Festa · Mártires de Belém',
      summary:
          'As crianças de Belém sacrificadas pela crueldade de Herodes que a Igreja honra como primícias de Cristo.',
      historyParagraphs: [
        'Segundo o Evangelho de Mateus, temendo perder o trono ao saber do '
            'nascimento do Rei dos judeus, Herodes mandou matar os meninos de '
            'Belém enquanto a Sagrada Família fugia para o Egito.',
        'Desde os primeiros séculos, a Igreja venera essas crianças como '
            'mártires inocentes e reza pela proteção de toda infância ferida '
            'pela violência.',
      ],
      prayerTitle: 'Oração pelos Santos Inocentes',
      prayer:
          'Senhor Deus, que acolhestes em vossa glória os Santos Inocentes '
          'de Belém, protegei todas as crianças do mundo contra o abandono e '
          'a violência e concedei consolo aos que choram. Amém.',
    ),
    '12-29': DailySaint(
      id: 'sao-tomas-becket',
      name: 'São Tomás Becket',
      feastDate: '29 de dezembro',
      title: 'Bispo e Mártir',
      summary:
          'Arcebispo de Cantuária no século XII que defendeu a liberdade da Igreja diante do poder real.',
      historyParagraphs: [
        'Antigo chanceler e amigo do rei Henrique II da Inglaterra, Tomás '
            'Becket transformou profundamente sua vida ao ser nomeado '
            'arcebispo de Cantuária em 1162.',
        'Por recusar submeter a consciência e os direitos da Igreja ao '
            'arbítrio real, enfrentou o exílio e foi assassinado dentro da '
            'própria catedral em 29 de dezembro de 1170.',
      ],
      prayerTitle: 'Oração a São Tomás Becket',
      prayer:
          'Ó Deus, que destes a São Tomás Becket coragem para defender a '
          'liberdade da Igreja e a retidão da consciência, dai-nos fidelidade '
          'aos valores do Evangelho acima de qualquer temor humano. Amém.',
    ),
    '12-30': DailySaint(
      id: 'sagrada-familia-e-santo-egvino',
      name: 'Sagrada Família e Santo Egvino',
      feastDate: '30 de dezembro',
      title: 'Oitava do Natal · Vida de Nazaré',
      summary:
          'Nos dias que encerram o ano civil, a Igreja contempla o lar de Nazaré e a fidelidade pastoral.',
      historyParagraphs: [
        'Entre o Natal e o Ano Novo, a espiritualidade cristã volta-se para '
            'a família de Jesus, Maria e José, onde a vida simples é tecida '
            'pela oração, trabalho e cuidado mútuo.',
        'Nesta data recorda-se também Santo Egvino, bispo anglo-saxão do '
            'século VII–VIII em Worcester, lembrado pela defesa dos pobres e '
            'pela fundação da abadia de Evesham.',
      ],
      prayerTitle: 'Oração pela família',
      prayer:
          'Jesus, Maria e José, em vós contemplamos o esplendor do verdadeiro '
          'amor. Ajudai-nos a fazer de nossas famílias lugares de diálogo, '
          'perdão, oração e acolhida mútua. Amém.',
    ),
    '12-31': DailySaint(
      id: 'sao-silvestre-i',
      name: 'São Silvestre I',
      feastDate: '31 de dezembro',
      title: 'Papa · Pastor da Igreja na paz constantiniana',
      summary:
          'Pontífice que guiou a Igreja de Roma no século IV quando os cristãos conquistaram liberdade de culto.',
      historyParagraphs: [
        'Eleito bispo de Roma em 314, logo após o Edito de Milão, Silvestre '
            'pastoreou a comunidade romana durante o surgimento das grandes '
            'basílicas cristãs e a realização do Primeiro Concílio de Niceia.',
        'Ao encerrar o ano civil em sua memória, os cristãos agradecem a '
            'Deus pelas graças recebidas ao longo dos meses com o hino "Te Deum".',
      ],
      prayerTitle: 'Oração de agradecimento no fim do ano',
      prayer:
          'Senhor do tempo e da eternidade, pela intercessão de São Silvestre, '
          'nós vos agradecemos por todos os benefícios deste ano que termina. '
          'Perdoai nossas faltas e conduzi-nos em vossa paz ao novo ano. Amém.',
    ),
  };
}
