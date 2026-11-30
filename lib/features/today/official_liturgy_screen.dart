import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/site_footer.dart';

/// Abre [url] fora do app e retorna `false` quando não for possível.
typedef ExternalLinkOpener = Future<bool> Function(Uri url);

/// Liturgia do dia das Edições CNBB exibida dentro do app.
///
/// A página é renderizada pelo próprio site em uma WebView: o aplicativo não
/// copia nem armazena os textos.
class OfficialLiturgyScreen extends StatefulWidget {
  const OfficialLiturgyScreen({
    super.key,
    this.openExternally = _openInBrowser,
  });

  static final Uri officialUrl = Uri.https(
    'liturgiadiaria.edicoescnbb.com.br',
    '/',
  );

  /// Páginas das Edições CNBB permanecem no app; as demais abrem no navegador.
  static bool staysInApp(Uri url) {
    const domain = 'edicoescnbb.com.br';
    return url.scheme == 'https' &&
        (url.host == domain || url.host.endsWith('.$domain'));
  }

  final ExternalLinkOpener openExternally;

  static Future<bool> _openInBrowser(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  @override
  State<OfficialLiturgyScreen> createState() => _OfficialLiturgyScreenState();
}

class _OfficialLiturgyScreenState extends State<OfficialLiturgyScreen> {
  WebViewController? _controller;
  bool _loading = true;
  bool _failed = false;
  bool _canGoBack = false;

  @override
  void initState() {
    super.initState();
    // Nulo em plataformas sem WebView (por exemplo, a pré-visualização web).
    if (WebViewPlatform.instance == null) return;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onUrlChange: (_) => _updateCanGoBack(),
          onWebResourceError: (error) {
            // Falhas de imagens ou scripts secundários não derrubam a página.
            if (error.isForMainFrame != true || !mounted) return;
            setState(() {
              _loading = false;
              _failed = true;
            });
          },
        ),
      )
      ..loadRequest(OfficialLiturgyScreen.officialUrl);
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final url = Uri.tryParse(request.url);
    if (!request.isMainFrame ||
        (url != null && OfficialLiturgyScreen.staysInApp(url))) {
      return NavigationDecision.navigate;
    }
    if (url != null) unawaited(_openOutside(url));
    return NavigationDecision.prevent;
  }

  Future<void> _openOutside(Uri url) async {
    var opened = false;
    try {
      opened = await widget.openExternally(url);
    } catch (_) {
      opened = false;
    }
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir este link.')),
    );
  }

  Future<void> _updateCanGoBack() async {
    final canGoBack = await _controller?.canGoBack() ?? false;
    if (mounted && canGoBack != _canGoBack) {
      setState(() => _canGoBack = canGoBack);
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _failed = false;
    });
    _controller?.loadRequest(OfficialLiturgyScreen.officialUrl);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    // O "voltar" do aparelho percorre o histórico do site antes de sair.
    return PopScope(
      canPop: !_canGoBack || _failed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller?.goBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Liturgia do dia'),
          // A seta do topo sempre fecha a tela e volta para "Hoje".
          leading: IconButton(
            key: const Key('official_liturgy_close_button'),
            tooltip: 'Fechar',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        bottomNavigationBar: const SiteFooter(bottomBar: true),
        body: SafeArea(
          top: false,
          child: switch (controller) {
            null => const EmptyStateView(
              title: 'Liturgia indisponível nesta plataforma',
              message: 'Abra o aplicativo em um celular Android ou iOS.',
              icon: Icons.phonelink_off_outlined,
            ),
            _ when _failed => ErrorStateView(
              title: 'Não foi possível carregar a liturgia',
              message: 'Verifique sua conexão com a internet e tente de novo.',
              onRetry: _retry,
            ),
            _ => Stack(
              children: [
                WebViewWidget(controller: controller),
                if (_loading) const LinearProgressIndicator(),
              ],
            ),
          },
        ),
      ),
    );
  }
}
