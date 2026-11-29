import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'official_liturgy_screen.dart';

/// Acesso, na tela "Hoje", à liturgia do dia publicada pelas Edições CNBB.
///
/// No app a página abre em uma WebView interna; na web, em uma nova aba, pois
/// o `webview_flutter` não atende o navegador.
class OfficialLiturgyCard extends StatelessWidget {
  const OfficialLiturgyCard({
    super.key,
    this.opensInNewTab = kIsWeb,
    this.openNewTab = _openNewTab,
  });

  final bool opensInNewTab;
  final ExternalLinkOpener openNewTab;

  static Future<bool> _openNewTab(Uri url) =>
      launchUrl(url, webOnlyWindowName: '_blank');

  Future<void> _open(BuildContext context) async {
    if (!opensInNewTab) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const OfficialLiturgyScreen()),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      // Chamado direto no clique para o navegador não bloquear a nova aba.
      opened = await openNewTab(OfficialLiturgyScreen.officialUrl);
    } catch (_) {
      opened = false;
    }
    if (opened || !messenger.mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir este link.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Liturgia oficial de hoje',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              opensInNewTab
                  ? 'Leituras publicadas no site das Edições CNBB. '
                        'Abre em uma nova aba.'
                  : 'Leituras publicadas no site das Edições CNBB. '
                        'Requer internet.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('today_official_liturgy_button'),
              onPressed: () => _open(context),
              icon: Icon(
                opensInNewTab
                    ? Icons.open_in_new_rounded
                    : Icons.auto_stories_outlined,
              ),
              label: const Text('Abrir liturgia do dia'),
            ),
          ],
        ),
      ),
    );
  }
}
