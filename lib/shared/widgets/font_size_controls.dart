import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';

/// Controles rápidos e acessíveis para ajustar o tamanho da fonte de leitura.
class FontSizeControls extends StatelessWidget {
  const FontSizeControls({
    super.key,
    required this.settings,
    this.compact = false,
  });

  final AppSettingsController settings;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final sizeLabel = '${settings.fontSize.round()} pt';
        return Semantics(
          label: 'Controle de tamanho da fonte. Atual: $sizeLabel.',
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                key: const Key('decrease_font_button'),
                tooltip: 'Diminuir tamanho da fonte',
                onPressed: settings.canDecreaseFont
                    ? settings.decreaseFont
                    : null,
                icon: const Icon(Icons.text_decrease),
              ),
              Text(
                sizeLabel,
                key: const Key('current_font_size_label'),
                style: Theme.of(context).textTheme.labelLarge,
              ),
              IconButton(
                key: const Key('increase_font_button'),
                tooltip: 'Aumentar tamanho da fonte',
                onPressed: settings.canIncreaseFont
                    ? settings.increaseFont
                    : null,
                icon: const Icon(Icons.text_increase),
              ),
              if (!compact)
                TextButton(
                  onPressed:
                      settings.fontSize != AppSettingsController.defaultFontSize
                      ? settings.resetFont
                      : null,
                  child: const Text('Padrão'),
                ),
            ],
          ),
        );
      },
    );
  }
}
