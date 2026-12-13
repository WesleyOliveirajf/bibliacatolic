import 'package:material_ui/material_ui.dart';

import '../../data/audio/ambient_audio_service.dart';

IconData ambientSoundIcon(AmbientSound sound) {
  return switch (sound) {
    AmbientSound.off => Icons.volume_off_rounded,
    AmbientSound.rain => Icons.water_drop_rounded,
    AmbientSound.fireplace => Icons.local_fire_department_rounded,
    AmbientSound.meditation => Icons.self_improvement_rounded,
  };
}

/// Botão no cabeçalho do site para abrir o controle de som ambiente.
class AmbientSoundHeaderButton extends StatelessWidget {
  const AmbientSoundHeaderButton({
    super.key,
    required this.controller,
    required this.wide,
    required this.onPressed,
  });

  final AmbientAudioController controller;
  final bool wide;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final active = controller.isPlaying;
        final icon = active
            ? ambientSoundIcon(controller.sound)
            : Icons.headphones_outlined;
        final label = active ? controller.sound.label : 'Som';
        final tooltip = active
            ? 'Som ambiente: ${controller.sound.label} (${controller.volumePercent}%)'
            : 'Som ambiente (chuva, fogueira ou meditação)';

        if (wide) {
          return Tooltip(
            message: tooltip,
            child: OutlinedButton.icon(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: active
                    ? colors.onPrimaryContainer
                    : colors.onSurface,
                backgroundColor: active
                    ? colors.primaryContainer
                    : colors.surface,
                side: BorderSide(
                  color: active ? colors.primary : colors.outlineVariant,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                minimumSize: const Size(0, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: Icon(
                icon,
                size: 18,
                color: active ? colors.primary : colors.tertiary,
              ),
              label: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          );
        }

        return IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: active
                ? colors.primaryContainer
                : colors.surfaceContainerHigh.withValues(alpha: 0.75),
            foregroundColor: active
                ? colors.onPrimaryContainer
                : colors.onSurface,
            side: BorderSide(
              color: active
                  ? colors.primary
                  : colors.outlineVariant.withValues(alpha: 0.8),
            ),
          ),
          icon: Icon(icon, size: 20),
        );
      },
    );
  }
}

/// Controle discreto no canto superior das páginas internas, onde o
/// cabeçalho do site não aparece. No restante do site o som fica no topo.
class AmbientSoundFloatingButton extends StatelessWidget {
  const AmbientSoundFloatingButton({
    super.key,
    required this.controller,
    required this.onOpenSheet,
  });

  final AmbientAudioController controller;
  final VoidCallback onOpenSheet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final active = controller.isPlaying;
        final icon = active
            ? ambientSoundIcon(controller.sound)
            : Icons.headphones_outlined;
        final label =
            '${controller.sound.label} • ${controller.volumePercent}%';
        final tooltip = active
            ? 'Ajustar som ambiente (${controller.sound.label}, ${controller.volumePercent}%)'
            : 'Abrir som ambiente (chuva, fogueira ou meditação)';

        if (!active) {
          return Material(
            key: const Key('floating_ambient_sound_button'),
            color: colors.surfaceContainerLow,
            elevation: 1,
            shadowColor: colors.shadow.withValues(alpha: 0.16),
            shape: CircleBorder(side: BorderSide(color: colors.outlineVariant)),
            clipBehavior: Clip.antiAlias,
            child: Semantics(
              button: true,
              label: tooltip,
              child: InkWell(
                key: const Key('floating_ambient_sound_trigger'),
                onTap: onOpenSheet,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.headphones_outlined,
                    size: 18,
                    color: colors.tertiary,
                  ),
                ),
              ),
            ),
          );
        }

        return Material(
          key: const Key('floating_ambient_sound_button'),
          color: active ? colors.primaryContainer : colors.surfaceContainerLow,
          elevation: 3,
          shadowColor: colors.shadow.withValues(alpha: 0.22),
          shape: StadiumBorder(
            side: BorderSide(
              color: active ? colors.primary : colors.outlineVariant,
              width: active ? 1.2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                button: true,
                label: tooltip,
                child: InkWell(
                  key: const Key('floating_ambient_sound_trigger'),
                  onTap: onOpenSheet,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(12, 9, active ? 8 : 14, 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 18,
                          color: active ? colors.primary : colors.tertiary,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: active
                                ? colors.onPrimaryContainer
                                : colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (active) ...[
                Container(
                  width: 1,
                  height: 20,
                  color: colors.primary.withValues(alpha: 0.25),
                ),
                Semantics(
                  button: true,
                  label: 'Desligar som ambiente',
                  child: InkWell(
                    key: const Key('floating_ambient_sound_stop'),
                    onTap: controller.stop,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 9, 10, 9),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Abre o painel de som ambiente de forma responsiva (dialog em desktop,
/// bottom sheet em telas estreitas).
Future<void> showAmbientSoundSheet(
  BuildContext context,
  AmbientAudioController controller,
) {
  final isWide = MediaQuery.sizeOf(context).width >= 600;
  if (isWide) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colors = theme.colorScheme;
        return Dialog(
          backgroundColor: colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.headphones_rounded,
                        color: colors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Som ambiente',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Fundo suave para leitura e oração',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AmbientSoundPanel(controller: controller),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final colors = theme.colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.headphones_rounded,
                    color: colors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Som ambiente',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Fundo suave para leitura e oração',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AmbientSoundPanel(controller: controller),
            ],
          ),
        ),
      );
    },
  );
}

/// Seletor de som ambiente (Desligado, Chuva, Fogueira, Meditação) e controle
/// de volume contínuo. Reutilizado no painel rápido do topo e nos Ajustes.
class AmbientSoundPanel extends StatelessWidget {
  const AmbientSoundPanel({super.key, required this.controller});

  final AmbientAudioController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final volumePercent = controller.volumePercent;
        final isLowVolume = volumePercent > 0 && volumePercent <= 30;
        final isDefaultVolume =
            (controller.volume - AmbientAudioController.defaultVolume).abs() <
            0.01;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = (constraints.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: AmbientSound.values.map((option) {
                    final selected = controller.sound == option;
                    return SizedBox(
                      width: itemWidth.clamp(130.0, 260.0),
                      child: _AmbientOptionTile(
                        key: Key('ambient_sound_${option.name}'),
                        sound: option,
                        selected: selected,
                        onTap: () => controller.selectSound(option),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Volume do fundo',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isLowVolume
                              ? '$volumePercent% • suave'
                              : '$volumePercent%',
                          key: const Key('ambient_volume_label'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isDefaultVolume)
                  TextButton(
                    key: const Key('ambient_volume_reset'),
                    onPressed: () => controller.setVolume(
                      AmbientAudioController.defaultVolume,
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Suave (18%)'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                IconButton(
                  key: const Key('ambient_volume_mute_button'),
                  tooltip: volumePercent == 0
                      ? 'Restaurar volume suave'
                      : 'Silenciar volume',
                  onPressed: () => controller.setVolume(
                    volumePercent == 0
                        ? AmbientAudioController.defaultVolume
                        : 0.0,
                  ),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    volumePercent == 0
                        ? Icons.volume_off_rounded
                        : Icons.volume_down_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Expanded(
                  child: Slider(
                    key: const Key('ambient_volume_slider'),
                    value: controller.volume,
                    min: AmbientAudioController.minVolume,
                    max: AmbientAudioController.maxVolume,
                    label: '$volumePercent%',
                    onChanged: controller.setVolume,
                  ),
                ),
                Icon(
                  Icons.volume_up_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
            if (controller.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                controller.errorMessage!,
                key: const Key('ambient_error_text'),
                style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _AmbientOptionTile extends StatelessWidget {
  const _AmbientOptionTile({
    super.key,
    required this.sound,
    required this.selected,
    required this.onTap,
  });

  final AmbientSound sound;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: '${sound.label}: ${sound.subtitle}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? colors.primaryContainer
                  : colors.surfaceContainerHigh.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? colors.primary : colors.outlineVariant,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  ambientSoundIcon(sound),
                  size: 20,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        sound.label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: selected
                              ? colors.onPrimaryContainer
                              : colors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        sound.subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: selected
                              ? colors.onPrimaryContainer.withValues(
                                  alpha: 0.85,
                                )
                              : colors.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
