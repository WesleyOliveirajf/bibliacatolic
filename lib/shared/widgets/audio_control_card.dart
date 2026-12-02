import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../data/audio/audio_service.dart';

/// Controle de leitura em voz alta (TTS nativo do dispositivo ou navegador)
/// para o trecho aberto.
///
/// Prioriza automaticamente vozes naturais em português, permite escolher a
/// voz disponível, ajustar a velocidade (0,75x a 2x) e navegar entre trechos.
class AudioControlCard extends StatefulWidget {
  const AudioControlCard({
    super.key,
    required this.audioService,
    required this.settings,
    required this.contentId,
    required this.contentTitle,
    required this.segments,
  });

  final AudioService audioService;
  final AppSettingsController settings;
  final String contentId;
  final String contentTitle;
  final List<AudioSegment> segments;

  @override
  State<AudioControlCard> createState() => _AudioControlCardState();
}

class _AudioControlCardState extends State<AudioControlCard> {
  @override
  void initState() {
    super.initState();
    _restoreSavedPreferences();
  }

  Future<void> _restoreSavedPreferences() async {
    await widget.audioService.refreshVoices();
    if (!mounted) return;
    if (widget.audioService.state.status != AudioPlaybackStatus.idle) return;

    final savedRate = widget.settings.speechRate;
    if ((widget.audioService.state.speechRate - savedRate).abs() > 0.01) {
      await widget.audioService.setSpeechRate(savedRate);
      if (!mounted) return;
    }

    final savedVoiceId = widget.settings.preferredVoiceId;
    if (savedVoiceId != null &&
        widget.audioService.state.status == AudioPlaybackStatus.idle) {
      for (final voice in widget.audioService.state.availableVoices) {
        if (voice.id == savedVoiceId &&
            widget.audioService.state.selectedVoice != voice) {
          await widget.audioService.selectVoice(voice);
          break;
        }
      }
    }
  }

  String _formatRate(double rate) {
    final text = rate.toStringAsFixed(rate == rate.roundToDouble() ? 1 : 2);
    return '${text.replaceAll('.', ',')}x';
  }

  Future<void> _startPlayback() async {
    await widget.audioService.setSpeechRate(widget.settings.speechRate);
    await widget.audioService.play(
      contentId: widget.contentId,
      title: widget.contentTitle,
      segments: widget.segments,
    );
  }

  Future<void> _selectRate(double rate) async {
    widget.settings.setSpeechRate(rate);
    await widget.audioService.setSpeechRate(rate);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ValueListenableBuilder<AudioPlaybackState>(
      valueListenable: widget.audioService.stateListenable,
      builder: (context, playback, _) {
        final isThisContent = playback.contentId == widget.contentId;
        final isPlayingHere = playback.isPlayingFor(widget.contentId);
        final isPausedHere = playback.isPausedFor(widget.contentId);
        final isInitializingHere =
            isThisContent &&
            playback.status == AudioPlaybackStatus.initializing;
        final isVoiceUnavailable =
            isThisContent &&
            playback.status == AudioPlaybackStatus.voiceUnavailable;
        final isErrorHere =
            isThisContent && playback.status == AudioPlaybackStatus.error;

        final badgeLabel = switch (true) {
          _ when isPlayingHere && playback.usingCloudVoice => 'Voz neural',
          _ when isPlayingHere => 'Reproduzindo',
          _ when isPausedHere => 'Pausado',
          _ when isInitializingHere => 'Preparando...',
          _ when isVoiceUnavailable => 'Voz indisponível',
          _ when isErrorHere => 'Erro no áudio',
          _ when playback.usingCloudVoice => 'Voz neural',
          _ when playback.selectedVoice?.isNatural == true => 'Voz natural',
          _ => 'TTS local',
        };

        final headline = isThisContent
            ? playback.statusHeadline
            : 'Leitura em voz alta';

        final selectedVoiceLabel = playback.selectedVoice?.displayLabel;
        final detail = isThisContent
            ? playback.statusDetail
            : selectedVoiceLabel != null
            ? 'Voz selecionada: $selectedVoiceLabel. Toque em Ouvir para '
                  'escutar este texto em português.'
            : 'Toque em Ouvir para escutar este texto em português.';

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  spacing: 8,
                  overflowSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isVoiceUnavailable
                              ? Icons.voice_over_off_outlined
                              : isPlayingHere
                              ? Icons.volume_up
                              : Icons.record_voice_over_outlined,
                          color: isVoiceUnavailable || isErrorHere
                              ? colorScheme.error
                              : colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Leitura em áudio',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Chip(
                      key: const Key('audio_status_chip'),
                      visualDensity: VisualDensity.compact,
                      label: Text(badgeLabel, style: textTheme.labelSmall),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  headline,
                  key: const Key('audio_status_headline'),
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!isPlayingHere && !isPausedHere)
                      Semantics(
                        button: true,
                        label: 'Ouvir ${widget.contentTitle} em voz alta',
                        child: FilledButton.icon(
                          key: const Key('audio_listen_button'),
                          onPressed: isInitializingHere ? null : _startPlayback,
                          icon: const Icon(Icons.play_arrow),
                          label: Text(
                            isInitializingHere ? 'Preparando...' : 'Ouvir',
                          ),
                        ),
                      ),
                    if (isPlayingHere)
                      FilledButton.tonalIcon(
                        key: const Key('audio_pause_button'),
                        onPressed: widget.audioService.pause,
                        icon: const Icon(Icons.pause),
                        label: const Text('Pausar'),
                      ),
                    if (isPausedHere)
                      FilledButton.icon(
                        key: const Key('audio_resume_button'),
                        onPressed: widget.audioService.resume,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Retomar'),
                      ),
                    if (isPlayingHere || isPausedHere) ...[
                      OutlinedButton.icon(
                        key: const Key('audio_stop_button'),
                        onPressed: widget.audioService.stop,
                        icon: const Icon(Icons.stop),
                        label: const Text('Parar'),
                      ),
                      IconButton.outlined(
                        key: const Key('audio_prev_button'),
                        tooltip: 'Trecho anterior',
                        onPressed: playback.canGoPrevious
                            ? widget.audioService.previousSegment
                            : null,
                        icon: const Icon(Icons.skip_previous),
                      ),
                      IconButton.outlined(
                        key: const Key('audio_next_button'),
                        tooltip: 'Próximo trecho',
                        onPressed: playback.canGoNext
                            ? widget.audioService.nextSegment
                            : null,
                        icon: const Icon(Icons.skip_next),
                      ),
                    ],
                  ],
                ),
                if (playback.availableVoices.length > 1) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Voz',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: playback.availableVoices.take(6).map((voice) {
                      final selected = playback.selectedVoice == voice;
                      return ChoiceChip(
                        key: Key('audio_voice_${voice.name}'),
                        visualDensity: VisualDensity.compact,
                        selected: selected,
                        label: Text(voice.displayLabel),
                        onSelected: (_) {
                          widget.settings.setPreferredVoiceId(voice.id);
                          widget.audioService.selectVoice(voice);
                        },
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: widget.settings,
                  builder: (context, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Velocidade da voz',
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: AudioPlaybackState.supportedRates.map((
                            rate,
                          ) {
                            final selected =
                                (widget.settings.speechRate - rate).abs() <
                                0.01;
                            return ChoiceChip(
                              key: Key('audio_rate_$rate'),
                              visualDensity: VisualDensity.compact,
                              selected: selected,
                              label: Text(_formatRate(rate)),
                              onSelected: (_) => _selectRate(rate),
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
