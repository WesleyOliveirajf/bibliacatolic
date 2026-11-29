import 'package:estudo_biblico/features/today/official_liturgy_card.dart';
import 'package:estudo_biblico/features/today/official_liturgy_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_webview_platform.dart';

void main() {
  late FakeWebViewPlatform webView;
  late List<Uri> openedOutside;

  setUp(() {
    webView = FakeWebViewPlatform();
    WebViewPlatform.instance = webView;
    openedOutside = [];
  });

  Future<void> pumpScreen(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: OfficialLiturgyScreen(
          openExternally: (url) async {
            openedOutside.add(url);
            return true;
          },
        ),
      ),
    );
  }

  testWidgets('o cartão abre a liturgia dentro do app', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: OfficialLiturgyCard())),
    );

    await tester.tap(find.byKey(const Key('today_official_liturgy_button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const Key('fake_webview')), findsOneWidget);
    expect(webView.loadedUrls, [OfficialLiturgyScreen.officialUrl]);

    await tester.tap(find.byKey(const Key('official_liturgy_close_button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(OfficialLiturgyScreen), findsNothing);
  });

  testWidgets('na web o cartão abre a liturgia em uma nova aba', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OfficialLiturgyCard(
            opensInNewTab: true,
            openNewTab: (url) async {
              openedOutside.add(url);
              return true;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('today_official_liturgy_button')));
    await tester.pump();

    expect(openedOutside, [OfficialLiturgyScreen.officialUrl]);
    expect(find.byType(OfficialLiturgyScreen), findsNothing);
    expect(webView.loadedUrls, isEmpty);
  });

  testWidgets('só páginas das Edições CNBB permanecem no app', (tester) async {
    await pumpScreen(tester);

    Future<NavigationDecision> navigate(String url) async => webView.delegate
        .onNavigationRequest(NavigationRequest(url: url, isMainFrame: true));

    expect(
      await navigate('https://liturgiadiaria.edicoescnbb.com.br/dinamic/x'),
      NavigationDecision.navigate,
    );
    expect(openedOutside, isEmpty);

    for (final url in [
      'https://api.whatsapp.com/send',
      'https://edicoescnbb.com.br.exemplo.com/',
      'http://www.edicoescnbb.com.br/',
    ]) {
      expect(await navigate(url), NavigationDecision.prevent, reason: url);
    }
    expect(openedOutside, hasLength(3));
  });

  testWidgets('mostra erro quando a página não carrega e permite repetir', (
    tester,
  ) async {
    await pumpScreen(tester);

    webView.delegate.onWebResourceError(
      const WebResourceError(
        errorCode: -2,
        description: 'sem rede',
        isForMainFrame: true,
      ),
    );
    await tester.pump();
    // A WebView ainda avisa o fim do carregamento depois de uma falha.
    webView.delegate.onPageFinished('about:blank');
    await tester.pump();

    expect(find.text('Não foi possível carregar a liturgia'), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pump();

    expect(find.byKey(const Key('fake_webview')), findsOneWidget);
    expect(webView.loadedUrls, hasLength(2));
  });

  testWidgets('falha em recurso secundário não derruba a página', (
    tester,
  ) async {
    await pumpScreen(tester);

    webView.delegate.onWebResourceError(
      const WebResourceError(
        errorCode: -2,
        description: 'imagem',
        isForMainFrame: false,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('fake_webview')), findsOneWidget);
  });

  testWidgets('voltar do aparelho percorre o histórico do site', (
    tester,
  ) async {
    await pumpScreen(tester);
    webView.canGoBack = true;
    webView.delegate.onUrlChange(const UrlChange(url: 'https://x'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(webView.goBackCalls, 1);
    expect(find.byType(OfficialLiturgyScreen), findsOneWidget);
  });
}
