class LiturgicalReading {
  const LiturgicalReading({
    required this.id,
    required this.kind,
    required this.reference,
    required this.title,
    required this.sourceCredit,
    required this.paragraphs,
  });

  final String id;
  final String kind;
  final String reference;
  final String title;
  final String sourceCredit;
  final List<String> paragraphs;

  String get fullText => paragraphs.join('\n\n');

  factory LiturgicalReading.fromJson(Map<String, dynamic> json) {
    final rawParagraphs = json['paragraphs'] as List<dynamic>? ?? const [];
    return LiturgicalReading(
      id: json['id'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      reference: json['reference'] as String? ?? '',
      title: json['title'] as String? ?? '',
      sourceCredit: json['sourceCredit'] as String? ?? '',
      paragraphs: rawParagraphs.map((item) => item.toString()).toList(),
    );
  }
}

class DailyReflection {
  const DailyReflection({
    required this.id,
    required this.title,
    required this.anchorReference,
    required this.anchorExcerpt,
    required this.body,
    required this.supportingQuote,
    required this.supportingReference,
    required this.meditationQuestion,
    required this.closingPrayer,
    required this.editorialStatus,
  });

  final String id;
  final String title;
  final String anchorReference;
  final String anchorExcerpt;
  final String body;
  final String supportingQuote;
  final String supportingReference;
  final String meditationQuestion;
  final String closingPrayer;
  final String editorialStatus;

  String get fullText => [
    title,
    anchorExcerpt,
    body,
    supportingQuote,
    meditationQuestion,
    closingPrayer,
  ].join('\n\n');

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'anchorReference': anchorReference,
    'anchorExcerpt': anchorExcerpt,
    'body': body,
    'supportingQuote': supportingQuote,
    'supportingReference': supportingReference,
    'meditationQuestion': meditationQuestion,
    'closingPrayer': closingPrayer,
    'editorialStatus': editorialStatus,
  };

  factory DailyReflection.fromJson(Map<String, dynamic> json) {
    return DailyReflection(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      anchorReference: json['anchorReference'] as String? ?? '',
      anchorExcerpt: json['anchorExcerpt'] as String? ?? '',
      body: json['body'] as String? ?? '',
      supportingQuote: json['supportingQuote'] as String? ?? '',
      supportingReference: json['supportingReference'] as String? ?? '',
      meditationQuestion: json['meditationQuestion'] as String? ?? '',
      closingPrayer: json['closingPrayer'] as String? ?? '',
      editorialStatus: json['editorialStatus'] as String? ?? '',
    );
  }
}

class DailySaint {
  const DailySaint({
    required this.id,
    required this.name,
    required this.feastDate,
    required this.title,
    required this.summary,
    required this.historyParagraphs,
    required this.prayer,
    this.prayerTitle = '',
    this.imageAsset = 'assets/liturgy/pentecostes.jpg',
  });

  final String id;
  final String name;
  final String feastDate;
  final String title;
  final String summary;
  final List<String> historyParagraphs;
  final String prayer;
  final String prayerTitle;
  final String imageAsset;

  String get fullHistory => historyParagraphs.join('\n\n');

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'feastDate': feastDate,
    'title': title,
    'summary': summary,
    'historyParagraphs': historyParagraphs,
    'prayer': prayer,
    'prayerTitle': prayerTitle,
    'imageAsset': imageAsset,
  };

  factory DailySaint.fromJson(Map<String, dynamic> json) {
    final rawParagraphs =
        json['historyParagraphs'] as List<dynamic>? ?? const [];
    return DailySaint(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      feastDate: json['feastDate'] as String? ?? '',
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      historyParagraphs: rawParagraphs.map((item) => item.toString()).toList(),
      prayer: json['prayer'] as String? ?? '',
      prayerTitle: json['prayerTitle'] as String? ?? '',
      imageAsset:
          json['imageAsset'] as String? ?? 'assets/liturgy/pentecostes.jpg',
    );
  }
}

class LiturgicalDay {
  const LiturgicalDay({
    required this.isDemo,
    required this.demoNotice,
    required this.isoDate,
    required this.displayDate,
    required this.liturgicalSeason,
    required this.liturgicalColorName,
    required this.liturgicalColorHex,
    required this.celebrationRank,
    required this.celebrationTitle,
    required this.saintOfTheDay,
    this.saint,
    required this.sundayCycle,
    required this.weekdayCycle,
    required this.readings,
    required this.reflection,
    this.celebrationImageAsset,
    this.sourceNotice = '',
    required this.isReflectionDemo,
    required this.reflectionNotice,
  });

  final bool isDemo;
  final String demoNotice;
  final String isoDate;
  final String displayDate;
  final String liturgicalSeason;
  final String liturgicalColorName;
  final String liturgicalColorHex;
  final String celebrationRank;
  final String celebrationTitle;
  final String? celebrationImageAsset;
  final String saintOfTheDay;
  final DailySaint? saint;
  final String sundayCycle;
  final String weekdayCycle;
  final List<LiturgicalReading> readings;
  final DailyReflection reflection;

  /// Crédito das leituras reais; vazio quando o dia é de demonstração.
  final String sourceNotice;

  /// A reflexão pode ser de demonstração mesmo com leituras reais.
  final bool isReflectionDemo;
  final String reflectionNotice;

  LiturgicalDay withReflection(DailyReflection value) => LiturgicalDay(
    isDemo: isDemo,
    demoNotice: demoNotice,
    isoDate: isoDate,
    displayDate: displayDate,
    liturgicalSeason: liturgicalSeason,
    liturgicalColorName: liturgicalColorName,
    liturgicalColorHex: liturgicalColorHex,
    celebrationRank: celebrationRank,
    celebrationTitle: celebrationTitle,
    celebrationImageAsset: celebrationImageAsset,
    saintOfTheDay: saintOfTheDay,
    saint: saint,
    sundayCycle: sundayCycle,
    weekdayCycle: weekdayCycle,
    readings: readings,
    reflection: value,
    sourceNotice: sourceNotice,
    isReflectionDemo: false,
    reflectionNotice: '',
  );

  factory LiturgicalDay.fromJson(Map<String, dynamic> json) {
    final rawReadings = json['readings'] as List<dynamic>? ?? const [];
    final rawReflection =
        json['reflection'] as Map<String, dynamic>? ?? const {};
    final rawSaint = json['saint'];
    return LiturgicalDay(
      isDemo: json['isDemo'] as bool? ?? true,
      demoNotice: json['demoNotice'] as String? ?? '',
      isoDate: json['isoDate'] as String? ?? '',
      displayDate: json['displayDate'] as String? ?? '',
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      liturgicalColorName: json['liturgicalColorName'] as String? ?? '',
      liturgicalColorHex: json['liturgicalColorHex'] as String? ?? '#6A3D8A',
      celebrationRank: json['celebrationRank'] as String? ?? '',
      celebrationTitle: json['celebrationTitle'] as String? ?? '',
      celebrationImageAsset: json['celebrationImageAsset'] as String?,
      saintOfTheDay: json['saintOfTheDay'] as String? ?? '',
      saint: rawSaint is Map<String, dynamic>
          ? DailySaint.fromJson(rawSaint)
          : null,
      sundayCycle: json['sundayCycle'] as String? ?? '',
      weekdayCycle: json['weekdayCycle'] as String? ?? '',
      readings: rawReadings
          .map(
            (item) => LiturgicalReading.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      reflection: DailyReflection.fromJson(rawReflection),
      sourceNotice: json['sourceNotice'] as String? ?? '',
      isReflectionDemo:
          json['isReflectionDemo'] as bool? ?? json['isDemo'] as bool? ?? true,
      reflectionNotice:
          json['reflectionNotice'] as String? ??
          json['demoNotice'] as String? ??
          '',
    );
  }
}
