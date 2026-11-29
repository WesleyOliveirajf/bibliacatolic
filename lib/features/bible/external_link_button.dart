import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Botão que abre uma fonte ou licença fora do site/app. Não aparece quando o
/// endereço não é um link `https` válido.
class ExternalLinkButton extends StatelessWidget {
  const ExternalLinkButton({super.key, required this.url, required this.label});

  final String url;
  final String label;

  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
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
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return const SizedBox.shrink();
    }
    return OutlinedButton.icon(
      onPressed: () => _open(context, uri),
      icon: const Icon(Icons.open_in_new_rounded),
      label: Text(label),
    );
  }
}
