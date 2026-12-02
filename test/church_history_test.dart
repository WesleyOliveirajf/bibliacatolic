import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/features/history/church_history.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('a história tem eras únicas em ordem e com texto', () {
    final ids = ChurchHistory.eras.map((era) => era.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    for (final era in ChurchHistory.eras) {
      expect(era.title, isNotEmpty, reason: era.id);
      expect(era.period, isNotEmpty, reason: era.id);
      expect(era.paragraphs, isNotEmpty, reason: era.id);
    }
    expect(ChurchHistory.eras.first.id, 'origens');
  });

  testWidgets('a aba História abre a linha do tempo e expande uma era', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const EstudoBiblicoApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('História'));
    await tester.pumpAndSettle();
    expect(find.text('História do catolicismo'), findsOneWidget);
    expect(find.text('Origens cristãs'), findsOneWidget);

    final reformTitle = find.text('Reforma e Concílio de Trento');
    final scrollable = find.byType(Scrollable).hitTestable().first;
    await tester.scrollUntilVisible(reformTitle, 200, scrollable: scrollable);
    await tester.ensureVisible(reformTitle);
    await tester.pumpAndSettle();
    await tester.tap(reformTitle);
    await tester.pumpAndSettle();
    expect(find.textContaining('Martinho Lutero'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
