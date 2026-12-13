import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/site_backdrop.dart';
import '../../shared/widgets/site_footer.dart';
import 'pope.dart';

final _officialList = Uri.https(
  'www.vatican.va',
  '/content/vatican/pt/holy-father.html',
);

class PopesScreen extends StatefulWidget {
  const PopesScreen({super.key});

  @override
  State<PopesScreen> createState() => _PopesScreenState();
}

class _PopesScreenState extends State<PopesScreen> {
  late Future<List<Pope>> _catalog;
  AssetBundle? _bundle;
  String _query = '';
  bool _recentFirst = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    if (bundle != _bundle) {
      _bundle = bundle;
      _catalog = Pope.load(bundle);
    }
  }

  void _openPope(Pope pope) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => _PopeDetail(pope: pope)));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Pope>>(
      future: _catalog,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorStateView(
            title: 'Não foi possível carregar os papas',
            message: 'Tente abrir o catálogo novamente.',
            onRetry: () => setState(() => _catalog = Pope.load(_bundle!)),
          );
        }
        final popes = snapshot.data;
        if (popes == null) {
          return const LoadingStateView(message: 'Carregando os papas…');
        }
        return _buildCatalog(context, popes);
      },
    );
  }

  Widget _buildCatalog(BuildContext context, List<Pope> popes) {
    final theme = Theme.of(context);
    final query = Pope.normalizeQuery(_query);
    final ordered = _recentFirst ? popes.reversed : popes;
    final results = ordered.where((pope) => pope.matches(query)).toList();
    final current = popes.last;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final width = constraints.maxWidth / scale;
        final columns = width >= 1080 ? 3 : (width >= 670 ? 2 : 1);
        final horizontalPadding = width >= 670 ? 24.0 : 16.0;

        return CustomScrollView(
          key: const PageStorageKey('popes_catalog'),
          scrollCacheExtent: const ScrollCacheExtent.pixels(600),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                24,
                horizontalPadding,
                20,
              ),
              sliver: SliverList.list(
                children: [
                  Semantics(
                    header: true,
                    headingLevel: 1,
                    child: Text(
                      'História dos papas',
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Explore a sucessão de São Pedro a ${current.name}. Selecione um papa para ler sobre seu pontificado.',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('popes_search'),
                    onChanged: (value) => setState(() => _query = value),
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: 'Buscar papa',
                      hintText: 'Nome ou origem',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  if (current.current && query.isEmpty) ...[
                    const SizedBox(height: 24),
                    _CurrentPope(
                      pope: current,
                      onOpen: () => _openPope(current),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          '${results.length} ${results.length == 1 ? 'pontificado' : 'pontificados'}',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      DropdownButton<bool>(
                        key: const Key('popes_order'),
                        value: _recentFirst,
                        items: const [
                          DropdownMenuItem(
                            value: true,
                            child: Text('Mais recentes'),
                          ),
                          DropdownMenuItem(
                            value: false,
                            child: Text('Mais antigos'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _recentFirst = value);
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
                  title: 'Nenhum papa encontrado',
                  message: 'Tente buscar outro nome ou origem.',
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
                8,
                horizontalPadding,
                16,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _SourceLink(
                        label: 'Lista oficial da Santa Sé',
                        url: _officialList,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const SiteFooter(),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _resultAt(List<Pope> results, int index) {
    if (index >= results.length) return const SizedBox.shrink();
    final pope = results[index];
    return _PopeCard(pope: pope, onOpen: () => _openPope(pope));
  }
}

class _CurrentPope extends StatelessWidget {
  const _CurrentPope({required this.pope, required this.onOpen});

  final Pope pope;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    return Card(
      color: color.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final image = _Portrait(pope: pope, width: 144, height: 168);
            final description = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pontífice atual', style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                Text(pope.name, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text(pope.period, style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Text(pope.history, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: onOpen,
                  child: const Text('Conhecer a história'),
                ),
              ],
            );
            if (constraints.maxWidth < 500) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [image, const SizedBox(height: 16), description],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                image,
                const SizedBox(width: 24),
                Expanded(child: description),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PopeCard extends StatelessWidget {
  const _PopeCard({required this.pope, required this.onOpen});

  final Pope pope;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('pope_${pope.number}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _Portrait(pope: pope, width: 65, height: 76, decorative: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pope.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      pope.period,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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

class _Portrait extends StatelessWidget {
  const _Portrait({
    required this.pope,
    required this.width,
    required this.height,
    this.decorative = false,
    this.fit = BoxFit.cover,
  });

  final Pope pope;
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
            pope.image,
            width: width,
            height: height,
            cacheWidth: (width * dpr).round(),
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            fit: fit,
            alignment: const Alignment(0, -0.35),
            excludeFromSemantics: decorative,
            semanticLabel: '${pope.imageType} de ${pope.name}',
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

class _PopeDetail extends StatelessWidget {
  const _PopeDetail({required this.pope});

  final Pope pope;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imageLicenseUrl = pope.imageLicenseUrl;
    final portrait = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Portrait(pope: pope, width: 205, height: 230, fit: BoxFit.contain),
        const SizedBox(height: 10),
        Text(pope.imageType, style: theme.textTheme.labelLarge),
      ],
    );
    final biography = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pope.birthName.isNotEmpty)
          Text('Nome de nascimento: ${pope.birthName}'),
        if (pope.origin.isNotEmpty) Text('Origem: ${pope.origin}'),
        const SizedBox(height: 16),
        SelectableText(
          pope.history,
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            _SourceLink(label: 'Ficha da Santa Sé', url: pope.officialUrl),
            _SourceLink(label: 'Ler biografia', url: pope.biographyUrl),
          ],
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: const Text('História dos papas')),
      body: SiteBackdrop(
        child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
            children: [
              Semantics(
                header: true,
                headingLevel: 1,
                child: Text(pope.name, style: theme.textTheme.headlineLarge),
              ),
              const SizedBox(height: 8),
              Text(
                '${pope.number}º pontificado · ${pope.period}',
                style: theme.textTheme.titleMedium,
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
              const Divider(height: 24),
              Text(pope.imageTitle, style: theme.textTheme.bodySmall),
              if (pope.imageAuthor.isNotEmpty)
                Text(pope.imageAuthor, style: theme.textTheme.bodySmall),
              Wrap(
                spacing: 8,
                children: [
                  _SourceLink(
                    label: 'Créditos da imagem',
                    url: pope.imageSource,
                  ),
                  if (imageLicenseUrl != null)
                    _SourceLink(label: pope.imageLicense, url: imageLicenseUrl)
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(pope.imageLicense),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              const SiteFooter(),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _SourceLink extends StatelessWidget {
  const _SourceLink({required this.label, required this.url});

  final String label;
  final Uri url;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        try {
          if (await launchUrl(url, webOnlyWindowName: '_blank')) return;
        } catch (_) {
          // O sistema ou o navegador pode bloquear a abertura da página.
        }
        if (messenger.mounted) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Não foi possível abrir este link.')),
          );
        }
      },
      child: Text(label),
    );
  }
}
