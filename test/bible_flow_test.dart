import 'package:estudo_biblico/app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Percurso principal 2: Bíblia -> edição -> livro -> capítulo + ajuste de fonte',
    (tester) async {
      await tester.pumpWidget(const EstudoBiblicoApp());
      await tester.pumpAndSettle();

      // Vai para a aba Bíblia.
      await tester.tap(find.text('Bíblia'));
      await tester.pumpAndSettle();

      expect(find.text('Catálogo bíblico de demonstração'), findsOneWidget);

      // Seleciona edição Protestante Demo.
      await tester.tap(find.byKey(const Key('bible_edition_protestante-demo')));
      await tester.pumpAndSettle();

      // Sabedoria (deuterocanônico) não aparece na lista do cânon protestante.
      expect(
        find.byKey(const Key('bible_book_protestante-demo_sb')),
        findsNothing,
      );

      // Abre o livro Evangelho segundo João.
      final johnTile = find.byKey(const Key('bible_book_protestante-demo_jo'));
      await tester.scrollUntilVisible(
        johnTile,
        200,
        scrollable: find.byType(Scrollable).hitTestable().first,
      );
      await tester.ensureVisible(johnTile);
      await tester.pumpAndSettle();
      await tester.tap(johnTile);
      await tester.pumpAndSettle();

      // Escolhe o capítulo 3.
      await tester.tap(find.byKey(const Key('bible_chapter_jo_3')));
      await tester.pumpAndSettle();

      // Ajusta o tamanho da fonte no leitor.
      expect(find.text('17 pt'), findsOneWidget);
      await tester.tap(find.byKey(const Key('increase_font_button')));
      await tester.pumpAndSettle();
      expect(find.text('19 pt'), findsOneWidget);

      // Confirma versículo demonstrativo de Jo 3,16 (rolando se necessário).
      final verseFinder = find.byKey(const Key('bible_verse_jo_3_16'));
      await tester.scrollUntilVisible(
        verseFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(verseFinder, findsOneWidget);
    },
  );

  testWidgets(
    'Bíblia prevê Septuaginta sem exigir carga de texto e sinaliza livro deuterocanônico ao trocar edição',
    (tester) async {
      await tester.pumpWidget(const EstudoBiblicoApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bíblia'));
      await tester.pumpAndSettle();

      // Seleciona Septuaginta (LXX).
      await tester.tap(find.byKey(const Key('bible_edition_septuaginta-demo')));
      await tester.pumpAndSettle();
      final unavailable = find.byKey(
        const Key('bible_edition_unavailable_card'),
      );
      await tester.scrollUntilVisible(
        unavailable,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(unavailable, findsOneWidget);

      // Volta ao Cânon Católico (Demo), abre Sabedoria -> Capítulo 1.
      final catholicEdition = find.byKey(
        const Key('bible_edition_catolico-demo'),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        catholicEdition,
        -120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(catholicEdition);
      await tester.pumpAndSettle();

      final wisdomTile = find.byKey(const Key('bible_book_catolico-demo_sb'));
      await tester.scrollUntilVisible(
        wisdomTile,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(wisdomTile);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('bible_chapter_sb_1')));
      await tester.pumpAndSettle();
      final wisdomVerse = find.byKey(const Key('bible_verse_sb_1_1'));
      await tester.scrollUntilVisible(
        wisdomVerse,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(wisdomVerse, findsOneWidget);

      // Alterna para Protestante Demo no leitor: informa de modo neutro que o livro não está disponível.
      final readerProtestantChip = find.byKey(
        const Key('reader_edition_protestante-demo'),
      );
      await tester.scrollUntilVisible(
        readerProtestantChip,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(readerProtestantChip);
      await tester.pumpAndSettle();
      final missingBook = find.text('Livro ausente no cânon selecionado');
      await tester.scrollUntilVisible(
        missingBook,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(missingBook, findsOneWidget);
    },
  );
}
