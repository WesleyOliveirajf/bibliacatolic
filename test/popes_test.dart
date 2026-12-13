import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/features/popes/pope.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _catalogPath = 'assets/papas/papas.json';

class _PreloadedCatalog extends CachingAssetBundle {
  _PreloadedCatalog(this.catalog);

  final String catalog;

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    return key == _catalogPath
        ? catalog
        : rootBundle.loadString(key, cache: cache);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String catalog;
  setUpAll(() async {
    catalog = await rootBundle.loadString(_catalogPath);
  });

  test(
    'A sucessão oficial tem 267 pontificados com história e imagem',
    () async {
      final popes = await Pope.load(rootBundle);
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest.listAssets().toSet();

      expect(
        popes.map((pope) => pope.number),
        orderedEquals(List.generate(267, (i) => i + 1)),
      );
      expect(popes.first.name, 'São Pedro');
      expect(popes.last.name, 'Leão XIV');
      expect(popes.where((pope) => pope.current).single, popes.last);
      expect(
        popes
            .where((pope) => pope.name == 'Bento IX')
            .map((pope) => pope.number),
        [145, 147, 150],
      );
      for (final pope in popes) {
        expect(pope.history, isNotEmpty, reason: pope.name);
        expect(assets, contains(pope.image), reason: pope.name);
        expect(
          pope.imageSource.host,
          'commons.wikimedia.org',
          reason: pope.name,
        );
        expect(pope.imageLicense, isNotEmpty, reason: pope.name);
      }
    },
  );

  testWidgets('A aba Papas pesquisa sem acentos e abre a ficha no celular', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _PreloadedCatalog(catalog),
        child: const EstudoBiblicoApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Papas'));
    await tester.pumpAndSettle();
    expect(find.text('História dos papas'), findsOneWidget);
    expect(find.text('Pontífice atual'), findsOneWidget);

    final search = find.byKey(const Key('popes_search'));
    await tester.enterText(search, 'leao xiv');
    await tester.pumpAndSettle();
    expect(find.text('1 pontificado'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pope_267')));
    await tester.pumpAndSettle();
    expect(
      find.text('Nome de nascimento: Robert Francis Prevost'),
      findsOneWidget,
    );
    expect(find.text('Fotografia'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.enterText(search, 'sao pedro');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pope_1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
