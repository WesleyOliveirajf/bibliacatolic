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
  final String sundayCycle;
  final String weekdayCycle;
  final List<LiturgicalReading> readings;
  final DailyReflection reflection;

  /// Crédito das leituras reais; vazio quando o dia é de demonstração.
  final String sourceNotice;

  /// A reflexão pode ser de demonstração mesmo com leituras reais.
  final bool isReflectionDemo;
  final String reflectionNotice;

  factory LiturgicalDay.fromJson(Map<String, dynamic> json) {
    final rawReadings = json['readings'] as List<dynamic>? ?? const [];
    final rawReflection =
        json['reflection'] as Map<String, dynamic>? ?? const {};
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
