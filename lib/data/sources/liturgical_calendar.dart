enum _Season {
  advent('Advento', 'Roxo', '#6A3D8A', 'advento', 'advento-lanterna'),
  christmas('Natal', 'Branco', '#F2E8D2', 'natal', 'natal-estrela'),
  lent('Quaresma', 'Roxo', '#6A3D8A', 'quaresma', 'quaresma-deserto'),
  triduum('Tríduo Pascal', 'Branco', '#F2E8D2', 'eucaristia', 'quaresma'),
  easter('Páscoa', 'Branco', '#F2E8D2', 'pascoa', 'pascoa-emaus'),
  ordinary('Tempo Comum', 'Verde', '#417454', 'comum', 'comum-semeador');

  const _Season(
    this.label,
    this.colorName,
    this.colorHex,
    this.art,
    this.alternate,
  );

  final String label;
  final String colorName;
  final String colorHex;
  final String art;
  final String alternate;
}

typedef _Feast = ({
  String title,
  String art,
  String rank,
  String? colorName,
  String? colorHex,
});

/// Metadados locais do ciclo temporal e de algumas solenidades do Brasil.
/// Os demais dias usam uma apresentação do tempo litúrgico.
Map<String, String> celebrationForDate(DateTime date) {
  // Usa a data civil solicitada e calcula os intervalos sem efeitos do fuso.
  final day = DateTime.utc(date.year, date.month, date.day);
  final year = day.year;
  final easter = _easterSunday(year);
  final ashWednesday = _offset(easter, -46);
  final palmSunday = _offset(easter, -7);
  final holyThursday = _offset(easter, -3);
  final pentecost = _offset(easter, 49);
  final advent = _sundayOnOrAfter(DateTime.utc(year, 11, 27));
  final christmas = DateTime.utc(year, 12, 25);
  final epiphany = _sundayOnOrAfter(DateTime.utc(year, 1, 2));
  final baptism = _offset(epiphany, epiphany.day >= 7 ? 1 : 7);

  final _Season season;
  final DateTime seasonStart;
  if (!day.isAfter(baptism) || !day.isBefore(christmas)) {
    season = _Season.christmas;
    seasonStart = day.month == 12 ? christmas : DateTime.utc(year - 1, 12, 25);
  } else if (!day.isBefore(advent)) {
    season = _Season.advent;
    seasonStart = advent;
  } else if (!day.isBefore(ashWednesday) && day.isBefore(holyThursday)) {
    season = _Season.lent;
    seasonStart = ashWednesday;
  } else if (!day.isBefore(holyThursday) && day.isBefore(easter)) {
    season = _Season.triduum;
    seasonStart = holyThursday;
  } else if (!day.isBefore(easter) && !day.isAfter(pentecost)) {
    season = _Season.easter;
    seasonStart = easter;
  } else {
    season = _Season.ordinary;
    seasonStart = day.isBefore(ashWednesday)
        ? _offset(baptism, 1)
        : _offset(pentecost, 1);
  }

  final daysInSeason = day.difference(seasonStart).inDays;
  final feast = switch (day) {
    _ when day == christmas => _feast('Natal do Senhor', 'natal'),
    _ when day == epiphany => _feast('Epifania do Senhor', 'epifania'),
    _ when day == baptism => _feast(
      'Batismo do Senhor',
      'batismo',
      rank: 'Festa',
    ),
    _ when day == ashWednesday => _feast(
      'Quarta-feira de Cinzas',
      'quaresma',
      rank: '',
    ),
    _ when day == palmSunday => _feast(
      'Domingo de Ramos',
      'ramos',
      rank: '',
      red: true,
    ),
    _ when day == holyThursday => _feast(
      'Quinta-feira Santa',
      'eucaristia',
      rank: '',
    ),
    _ when day == _offset(easter, -2) => _feast(
      'Sexta-feira da Paixão',
      'quaresma',
      rank: '',
      red: true,
    ),
    _ when day == _offset(easter, -1) => _feast(
      'Sábado Santo',
      'quaresma-deserto',
      rank: '',
    ),
    _ when day == easter => _feast('Domingo de Páscoa', 'pascoa'),
    _ when day == _offset(easter, 42) => _feast(
      'Ascensão do Senhor',
      'ascensao',
    ),
    _ when day == pentecost => _feast('Pentecostes', 'pentecostes', red: true),
    _ when day == _offset(easter, 60) => _feast(
      'Corpus Christi',
      'eucaristia',
      white: true,
    ),
    _ when day == DateTime.utc(year, 10, 12) => _feast(
      'Nossa Senhora Aparecida',
      'aparecida',
      white: true,
    ),
    _ => null,
  };

  // Nos dias sem arte própria, alterna as duas cenas do mesmo tempo.
  final art =
      feast?.art ?? (daysInSeason.isEven ? season.art : season.alternate);

  final title =
      feast?.title ??
      switch (season) {
        _Season.advent when day.weekday == DateTime.sunday =>
          '${daysInSeason ~/ 7 + 1}º Domingo do Advento',
        _Season.advent => 'Dia do Advento',
        _Season.christmas => 'Dia do Tempo do Natal',
        _Season.lent when day.isAfter(palmSunday) => 'Semana Santa',
        _Season.lent when day.weekday == DateTime.sunday =>
          '${daysInSeason ~/ 7 + 1}º Domingo da Quaresma',
        _Season.lent => 'Dia da Quaresma',
        _Season.triduum => 'Tríduo Pascal',
        _Season.easter when day.weekday == DateTime.sunday =>
          '${daysInSeason ~/ 7 + 1}º Domingo da Páscoa',
        _Season.easter => 'Dia do Tempo Pascal',
        _Season.ordinary when day.weekday == DateTime.sunday =>
          'Domingo do Tempo Comum',
        _Season.ordinary => 'Dia do Tempo Comum',
      };

  final liturgicalYear = day.isBefore(advent) ? year : year + 1;
  final sundayCycle = ['C', 'A', 'B'][liturgicalYear % 3];
  return {
    'isoDate': day.toIso8601String().split('T').first,
    'displayDate':
        '${_weekdays[day.weekday - 1]}, ${day.day} de '
        '${_months[day.month - 1]} de ${day.year}',
    'celebrationTitle': title,
    'liturgicalSeason': season.label,
    'liturgicalColorName': feast?.colorName ?? season.colorName,
    'liturgicalColorHex': feast?.colorHex ?? season.colorHex,
    'celebrationRank': feast?.rank ?? '',
    'celebrationImageAsset': 'assets/liturgy/$art.jpg',
    'sundayCycle': 'Ano $sundayCycle',
    'weekdayCycle': liturgicalYear.isOdd ? 'Ciclo I' : 'Ciclo II',
  };
}

_Feast _feast(
  String title,
  String art, {
  String rank = 'Solenidade',
  bool red = false,
  bool white = false,
}) => (
  title: title,
  art: art,
  rank: rank,
  colorName: red ? 'Vermelho' : (white ? 'Branco' : null),
  colorHex: red ? '#A42C32' : (white ? '#F2E8D2' : null),
);

DateTime _offset(DateTime day, int days) => day.add(Duration(days: days));

DateTime _sundayOnOrAfter(DateTime day) => _offset(day, (7 - day.weekday) % 7);

// Computus gregoriano, pelo algoritmo de Meeus/Jones/Butcher.
DateTime _easterSunday(int year) {
  final goldenNumber = year % 19;
  final century = year ~/ 100;
  final yearOfCentury = year % 100;
  final solarCorrection = century ~/ 4;
  final lunarCorrection = (century - (century + 8) ~/ 25 + 1) ~/ 3;
  final epact =
      (19 * goldenNumber + century - solarCorrection - lunarCorrection + 15) %
      30;
  final weekday =
      (32 +
          2 * (century % 4) +
          2 * (yearOfCentury ~/ 4) -
          epact -
          yearOfCentury % 4) %
      7;
  final correction = (goldenNumber + 11 * epact + 22 * weekday) ~/ 451;
  final date = epact + weekday - 7 * correction + 114;
  return DateTime.utc(year, date ~/ 31, date % 31 + 1);
}

const _weekdays = [
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
  'Domingo',
];

const _months = [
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
