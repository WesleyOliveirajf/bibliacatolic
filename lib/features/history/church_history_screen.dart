import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/liturgical_style.dart';
import 'church_history.dart';

class ChurchHistoryScreen extends StatelessWidget {
  const ChurchHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return LiturgicalPage(
      children: [
        const LiturgicalHeading('História do catolicismo'),
        const SizedBox(height: 8),
        Text(
          'Uma visão geral da trajetória da Igreja, do cristianismo nascente aos '
          'dias de hoje. É um texto de apoio para estudo: não substitui obras '
          'acadêmicas nem o ensino oficial da Igreja.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        for (var index = 0; index < ChurchHistory.eras.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _EraCard(
              era: ChurchHistory.eras[index],
              initiallyExpanded: index == 0,
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Para aprofundar: Catecismo da Igreja Católica, documentos do Concílio '
          'Vaticano II e o site oficial vatican.va.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _EraCard extends StatelessWidget {
  const _EraCard({required this.era, required this.initiallyExpanded});

  final ChurchHistoryEra era;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: Key('church_history_era_${era.id}'),
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        leading: const LiturgicalIcon(Icons.history_outlined),
        title: Text(era.title, style: theme.textTheme.titleMedium),
        subtitle: Text(
          era.period,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        children: [
          for (final paragraph in era.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                paragraph,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}
