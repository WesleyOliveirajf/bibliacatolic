import 'package:estudo_biblico/data/sources/liturgical_calendar.dart';
import 'package:estudo_biblico/data/sources/local_demo_data_source.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/features/today/celebration_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Usa a data solicitada e alterna as artes em dias consecutivos', () {
    String? previousAsset;
    for (
      var date = DateTime.utc(2026);
      date.isBefore(DateTime.utc(2028));
      date = date.add(const Duration(days: 1))
    ) {
      final celebration = celebrationForDate(date);
      final asset = celebration['celebrationImageAsset'];
      expect(celebration['isoDate'], date.toIso8601String().split('T').first);
      expect(asset, isNot(previousAsset), reason: 'Data: $date');
      previousAsset = asset;
    }
  });

  testWidgets('Exibe a arte do dia junto com o título da celebração', (
    tester,
  ) async {
    final repository = LocalLiturgyRepository(LocalDemoDataSource());
    final dates = [
      (DateTime(2026, 11, 29), '1º Domingo do Advento', 'advento'),
      (DateTime(2026, 11, 30), 'Dia do Advento', 'advento-lanterna'),
      (DateTime(2026, 12, 25), 'Natal do Senhor', 'natal'),
      (DateTime(2027, 3, 28), 'Domingo de Páscoa', 'pascoa'),
      (DateTime(2027, 5, 16), 'Pentecostes', 'pentecostes'),
    ];

    for (final (date, title, art) in dates) {
      final day = (await repository.fetchDay(date))!;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CelebrationCard(day: day)),
        ),
      );
      await tester.pumpAndSettle();

      final image = tester.widget<Image>(
        find.byKey(const Key('today_celebration_image')),
      );
      final path = 'assets/liturgy/$art.jpg';
      expect(find.text(title), findsOneWidget);
      expect((image.image as ExactAssetImage).assetName, path);
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
      expect(day.isDemo, isTrue);
    }
  });
}
