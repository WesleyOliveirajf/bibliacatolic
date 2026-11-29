class CatechismSection {
  const CatechismSection({
    required this.editionId,
    required this.sectionCode,
    required this.sectionOrder,
    required this.sectionLevel,
    required this.title,
    this.parentSectionCode,
    this.subtitle = '',
  });

  final String editionId;
  final String sectionCode;
  final String? parentSectionCode;
  final int sectionOrder;
  final int sectionLevel;
  final String title;
  final String subtitle;
}

class CatechismEntry {
  const CatechismEntry({
    required this.editionId,
    required this.sectionCode,
    required this.entryNumber,
    required this.entryKind,
    required this.bodyText,
    this.questionText,
  });

  final String editionId;
  final String sectionCode;
  final int entryNumber;
  final String entryKind;
  final String? questionText;
  final String bodyText;

  bool get isQuestionAnswer =>
      entryKind == 'qa' && (questionText?.trim().isNotEmpty ?? false);
}

class CatechismEdition {
  const CatechismEdition({
    required this.id,
    required this.title,
    required this.languageCode,
    required this.textAvailable,
    this.licenseName = '',
    this.licenseUrl = '',
    this.sourceUrl = '',
    this.sourceVersion = '',
    this.attribution = '',
    this.notes = '',
    this.sections = const [],
  });

  final String id;
  final String title;
  final String languageCode;
  final bool textAvailable;
  final String licenseName;
  final String licenseUrl;
  final String sourceUrl;
  final String sourceVersion;
  final String attribution;
  final String notes;
  final List<CatechismSection> sections;

  List<CatechismSection> get topLevelSections =>
      sections.where((section) => section.parentSectionCode == null).toList();

  List<CatechismSection> childrenOf(String sectionCode) => sections
      .where((section) => section.parentSectionCode == sectionCode)
      .toList();
}

class LibraryCollection {
  const LibraryCollection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    required this.licenseRequirement,
    required this.plannedScope,
    required this.isContentAvailable,
  });

  final String id;
  final String title;
  final String subtitle;
  final String statusLabel;
  final String licenseRequirement;
  final String plannedScope;
  final bool isContentAvailable;

  factory LibraryCollection.fromJson(Map<String, dynamic> json) {
    return LibraryCollection(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      statusLabel: json['statusLabel'] as String? ?? '',
      licenseRequirement: json['licenseRequirement'] as String? ?? '',
      plannedScope: json['plannedScope'] as String? ?? '',
      isContentAvailable: json['isContentAvailable'] as bool? ?? false,
    );
  }
}

class LibraryCatalog {
  const LibraryCatalog({
    required this.isDemo,
    required this.demoNotice,
    required this.collections,
    this.catechisms = const [],
  });

  final bool isDemo;
  final String demoNotice;
  final List<LibraryCollection> collections;
  final List<CatechismEdition> catechisms;

  factory LibraryCatalog.fromJson(Map<String, dynamic> json) {
    final rawCollections = json['collections'] as List<dynamic>? ?? const [];
    return LibraryCatalog(
      isDemo: json['isDemo'] as bool? ?? true,
      demoNotice: json['demoNotice'] as String? ?? '',
      collections: rawCollections
          .map(
            (item) => LibraryCollection.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
