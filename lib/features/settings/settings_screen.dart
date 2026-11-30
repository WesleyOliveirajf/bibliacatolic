import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/ambient_audio_service.dart';
import '../../shared/widgets/ambient_sound_controls.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';

/// Tela de Ajustes (acessada pelo topo, sem nova aba).
///
/// Separa claramente controles funcionais na Etapa 1 (fonte e tema) daqueles
/// planejados para etapas posteriores (TTS, notificações, offline, Supabase).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    this.ambientAudio,
  });

  final AppSettingsController settings;
  final AmbientAudioController? ambientAudio;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          return LiturgicalPage(
            children: [
              const LiturgicalHeading('Leitura e aparência (funcionais)'),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tamanho da fonte',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FontSizeControls(settings: settings),
                      const SizedBox(height: 8),
                      Slider(
                        value: settings.fontSize,
                        min: AppSettingsController.minFontSize,
                        max: AppSettingsController.maxFontSize,
                        divisions: 7,
                        label: '${settings.fontSize.round()} pt',
                        onChanged: settings.setFontSize,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed:
                              settings.fontSize ==
                                  AppSettingsController.defaultFontSize
                              ? null
                              : settings.resetFont,
                          child: Text(
                            'Restaurar padrão (${AppSettingsController.defaultFontSize.round()} pt)',
                          ),
                        ),
                      ),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text(
                        'Prévia de leitura',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Texto demonstrativo para conferir conforto visual, '
                        'espaçamento e contraste com o tamanho de fonte atual.',
                        style: AppTheme.readingStyle(
                          context,
                          settings.fontSize,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tema visual',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppThemeChoice.values.map((candidate) {
                          return ChoiceChip(
                            key: Key('theme_choice_${candidate.name}'),
                            avatar: Icon(switch (candidate) {
                              AppThemeChoice.light => Icons.light_mode_outlined,
                              AppThemeChoice.sepia =>
                                Icons.auto_stories_outlined,
                              AppThemeChoice.dark => Icons.dark_mode_outlined,
                            }, size: 18),
                            label: Text(candidate.label),
                            selected: settings.themeChoice == candidate,
                            onSelected: (_) {
                              settings.setThemeChoice(candidate);
                            },
                          );
                        }).toList(),
                      ),
                      const Divider(height: 24),
                      Text(
                        'Fundo do site',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A cor sólida original do tema permanece salva caso '
                        'queira voltar ao visual anterior.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppBackgroundStyle.values.map((style) {
                          return ChoiceChip(
                            key: Key('background_style_${style.name}'),
                            avatar: Icon(switch (style) {
                              AppBackgroundStyle.sacredImage =>
                                Icons.church_outlined,
                              AppBackgroundStyle.solidColor =>
                                Icons.palette_outlined,
                            }, size: 18),
                            label: Text(style.label),
                            selected: settings.backgroundStyle == style,
                            onSelected: (_) {
                              settings.setBackgroundStyle(style);
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              if (ambientAudio != null) ...[
                const SizedBox(height: 14),
                Card(
                  key: const Key('settings_ambient_sound_card'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Som ambiente',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Escolha um fundo suave (chuva, fogueira ou '
                          'meditação) para acompanhar a leitura e a oração. '
                          'O volume começa bem baixo e você ajusta como '
                          'preferir.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AmbientSoundPanel(controller: ambientAudio!),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              const LiturgicalHeading(
                'Controles planejados (ainda não funcionais)',
              ),
              const SizedBox(height: 4),
              Text(
                'Os controles abaixo permanecem desativados neste template '
                'local conforme o roadmap da seção 18.2 do SDD.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              const _PlannedFeatureTile(
                icon: Icons.record_voice_over_outlined,
                title: 'Áudio em segundo plano com tela bloqueada',
                status: 'Ainda não funcional • Etapa 2',
                description:
                    'A leitura prioriza automaticamente vozes naturais em '
                    'português e permite escolher a voz e a velocidade '
                    '(0,75x a 2x) no controle de áudio de cada texto. Ouvir '
                    'com a tela bloqueada ainda não está disponível.',
              ),
              const SizedBox(height: 10),
              const _PlannedFeatureTile(
                icon: Icons.notifications_none_outlined,
                title: 'Notificações diárias',
                status: 'Ainda não funcional • Fase posterior',
                description:
                    'Lembretes configuráveis de liturgia e reflexão serão '
                    'implementados com permissões nativas de notificação.',
              ),
              const SizedBox(height: 10),
              const _PlannedFeatureTile(
                icon: Icons.cloud_off_outlined,
                title: 'Downloads offline e Supabase',
                status: 'Ainda não funcional • Etapa 3',
                description:
                    'Pacotes versionados e sincronização via Supabase serão '
                    'conectados somente após autorização formal das fontes.',
              ),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sobre este template local',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A leitura bíblica usa o catálogo do Supabase. As '
                        'leituras do dia vêm da API Liturgia Diária, um projeto '
                        'independente, e ainda não têm autorização para '
                        'publicação. Biblioteca e reflexão usam dados de '
                        'demonstração locais. A liturgia oficial é publicada '
                        'no site das Edições CNBB.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlannedFeatureTile extends StatelessWidget {
  const _PlannedFeatureTile({
    required this.icon,
    required this.title,
    required this.status,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String status;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: scheme.onSurfaceVariant),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      status,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
