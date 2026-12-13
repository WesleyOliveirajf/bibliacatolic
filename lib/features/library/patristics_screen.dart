import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../data/sources/search_text.dart';
import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../../shared/widgets/site_backdrop.dart';
import '../../shared/widgets/site_footer.dart';
import 'church_father.dart';

/// Catálogo ilustrado dos Padres da Igreja e Patriarcas da Patrística,
/// organizado no mesmo formato da tela de história dos papas.
class PatristicsScreen extends StatefulWidget {
  const PatristicsScreen({super.key, this.showAppBar = false});

  final bool showAppBar;

  @override
  State<PatristicsScreen> createState() => _PatristicsScreenState();
}

class _PatristicsScreenState extends State<PatristicsScreen> {
  String _query = '';
  PatristicGroup? _selectedGroup;
  bool _oldestFirst = true;

  void _openFather(ChurchFather father) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _FatherDetail(father: father)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = normalizeForSearch(_query);
    final ordered = _oldestFirst
        ? PatristicsCatalog.fathers
        : PatristicsCatalog.fathers.reversed;
    final results = ordered
        .where((father) {
          if (_selectedGroup != null && father.group != _selectedGroup) {
            return false;
          }
          if (query.isEmpty) return true;
          return father.matches(query);
        })
        .toList(growable: false);

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final width = constraints.maxWidth / scale;
        final columns = width >= 1080 ? 3 : (width >= 670 ? 2 : 1);
        final horizontalPadding = width >= 670 ? 24.0 : 16.0;

        return CustomScrollView(
          key: const PageStorageKey('patristics_catalog'),
          scrollCacheExtent: const ScrollCacheExtent.pixels(600),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                24,
                horizontalPadding,
                16,
              ),
              sliver: SliverList.list(
                children: [
                  Semantics(
                    header: true,
                    headingLevel: 1,
                    child: Text(
                      'Padres da Igreja e Patriarcas',
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Explore os Padres Apostólicos, Apologistas, Patriarcas e '
                    'Doutores dos primeiros séculos. Selecione um nome para '
                    'ver sua imagem e um breve resumo de sua vida.',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('patristics_search'),
                    onChanged: (value) => setState(() => _query = value),
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: 'Buscar na Patrística',
                      hintText: 'Nome, origem, período ou obra',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        key: const Key('patristics_filter_all'),
                        label: const Text('Todos'),
                        selected: _selectedGroup == null,
                        onSelected: (_) =>
                            setState(() => _selectedGroup = null),
                      ),
                      for (final group in PatristicGroup.values)
                        ChoiceChip(
                          key: Key('patristics_filter_${group.name}'),
                          label: Text(group.label),
                          selected: _selectedGroup == group,
                          onSelected: (_) => setState(() {
                            _selectedGroup = _selectedGroup == group
                                ? null
                                : group;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      Text(
                        results.length == PatristicsCatalog.fathers.length
                            ? '${results.length} Padres e Patriarcas'
                            : '${results.length} encontrados',
                        style: theme.textTheme.labelLarge,
                      ),
                      DropdownButton<bool>(
                        value: _oldestFirst,
                        items: const [
                          DropdownMenuItem(
                            value: true,
                            child: Text('Mais antigos'),
                          ),
                          DropdownMenuItem(
                            value: false,
                            child: Text('Mais recentes'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _oldestFirst = value);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (results.isEmpty)
              const SliverToBoxAdapter(
                child: EmptyStateView(
                  title: 'Nenhum Padre encontrado',
                  message: 'Tente buscar outro nome, cidade ou obra.',
                  icon: Icons.search_off_rounded,
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                sliver: SliverList.builder(
                  itemCount: (results.length + columns - 1) ~/ columns,
                  itemBuilder: (context, row) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var column = 0; column < columns; column++) ...[
                            if (column != 0) const SizedBox(width: 12),
                            Expanded(
                              child: _resultAt(results, row * columns + column),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                16,
                horizontalPadding,
                20,
              ),
              sliver: const SliverToBoxAdapter(child: SiteFooter()),
            ),
          ],
        );
      },
    );

    if (!widget.showAppBar) return content;

    return Scaffold(
      appBar: AppBar(title: const Text('Patrística e Patriarcas')),
      body: SiteBackdrop(child: content),
    );
  }

  Widget _resultAt(List<ChurchFather> results, int index) {
    if (index >= results.length) return const SizedBox.shrink();
    final father = results[index];
    return _FatherCard(father: father, onOpen: () => _openFather(father));
  }
}

class _FatherCard extends StatelessWidget {
  const _FatherCard({required this.father, required this.onOpen});

  final ChurchFather father;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('father_${father.id}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FatherPortrait(
                father: father,
                width: 68,
                height: 86,
                decorative: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      father.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${father.period} · ${father.title}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.tertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      father.summary,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FatherPortrait extends StatelessWidget {
  const _FatherPortrait({
    required this.father,
    required this.width,
    required this.height,
    this.decorative = false,
    this.fit = BoxFit.cover,
  });

  final ChurchFather father;
  final double width;
  final double height;
  final bool decorative;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          child: Image.asset(
            father.imageAsset,
            width: width,
            height: height,
            cacheWidth: (width * dpr).round(),
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            fit: fit,
            alignment: const Alignment(0, -0.35),
            excludeFromSemantics: decorative,
            semanticLabel: 'Retrato histórico de ${father.name}',
            errorBuilder: (_, _, _) => SizedBox(
              width: width,
              height: height,
              child: const Icon(Icons.person_outline_rounded),
            ),
          ),
        ),
      ),
    );
  }
}

class _FatherDetail extends StatelessWidget {
  const _FatherDetail({required this.father});

  final ChurchFather father;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final portrait = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FatherPortrait(
          father: father,
          width: 205,
          height: 245,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            father.group.label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    final biography = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Origem: ${father.origin}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < father.biography.length; i++) ...[
          SelectableText(
            father.biography[i],
            style: AppTheme.readingStyle(context, 17),
          ),
          if (i < father.biography.length - 1) const SizedBox(height: 14),
        ],
        if (father.keyWorks.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Principais obras',
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final work in father.keyWorks)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(work),
                ),
            ],
          ),
        ],
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Patrística e Patriarcas')),
      body: SiteBackdrop(
        child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Semantics(
                header: true,
                headingLevel: 1,
                child: Text(father.name, style: theme.textTheme.headlineLarge),
              ),
              const SizedBox(height: 8),
              Text(
                '${father.period} · ${father.title}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.tertiary,
                ),
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 620) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        portrait,
                        const SizedBox(width: 28),
                        Expanded(child: biography),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [portrait, const SizedBox(height: 20), biography],
                  );
                },
              ),
              if (father.quote.isNotEmpty) ...[
                const SizedBox(height: 24),
                Card(
                  color: scheme.tertiaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            LiturgicalCross(color: scheme.onTertiaryContainer),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Pensamento patrístico',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: scheme.onTertiaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '“${father.quote}”',
                          style: AppTheme.readingStyle(context, 17).copyWith(
                            color: scheme.onTertiaryContainer,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              const SiteFooter(),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
