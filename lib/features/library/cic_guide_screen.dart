import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../app/app_settings.dart';
import '../../data/sources/search_text.dart';
import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../../shared/widgets/site_footer.dart';

/// Seção oficial do Catecismo da Igreja Católica (CIC) no site do Vaticano.
///
/// Armazena apenas metadados de navegação (título, parte, intervalo de
/// parágrafos, temas e URL oficial) — sem copiar texto protegido.
class CicTopicSection {
  const CicTopicSection({
    required this.id,
    required this.partTitle,
    required this.title,
    required this.startParagraph,
    required this.endParagraph,
    required this.themes,
    required this.vaticanPath,
  });

  final String id;
  final String partTitle;
  final String title;
  final int startParagraph;
  final int endParagraph;
  final List<String> themes;
  final String vaticanPath;

  String get paragraphRangeLabel => '§ $startParagraph–$endParagraph';

  Uri get officialUri => Uri.parse(
    'https://www.vatican.va/archive/cathechism_po/index_new/$vaticanPath',
  );

  bool containsParagraph(int number) =>
      number >= startParagraph && number <= endParagraph;
}

/// Índice completo das 4 Partes + Prólogo (§ 1 a 2865) do CIC em português
/// apontando diretamente para as páginas oficiais em `vatican.va`.
abstract final class CicCatalog {
  static final Uri indexUri = Uri.parse(
    'https://www.vatican.va/archive/cathechism_po/index_new/prima-pagina-cic_po.html',
  );

  static final Uri compendiumUri = Uri.parse(
    'https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_po.html',
  );

  static const List<String> quickThemes = [
    'Credo',
    'Escritura',
    'Trindade',
    'Igreja',
    'Maria',
    'Liturgia',
    'Batismo',
    'Eucaristia',
    'Confissão',
    'Matrimônio',
    'Mandamentos',
    'Virtudes',
    'Oração',
    'Pai Nosso',
  ];

  static const List<CicTopicSection> sections = [
    CicTopicSection(
      id: 'prologo',
      partTitle: 'Prólogo',
      title: 'A vida do homem: conhecer e amar a Deus',
      startParagraph: 1,
      endParagraph: 25,
      themes: ['Doutrina', 'Catequese', 'Prólogo', 'Fé'],
      vaticanPath: 'prologo%201-25_po.html',
    ),
    // Primeira Parte — A Profissão da Fé
    CicTopicSection(
      id: 'p1s1c1',
      partTitle: 'Primeira Parte — A Profissão da Fé',
      title: 'O homem é «capaz» de Deus',
      startParagraph: 26,
      endParagraph: 49,
      themes: ['Deus', 'Desejo de Deus', 'Razão e Fé'],
      vaticanPath: 'p1s1c1_26-49_po.html',
    ),
    CicTopicSection(
      id: 'p1s1c2',
      partTitle: 'Primeira Parte — A Profissão da Fé',
      title: 'Deus ao encontro do homem (Revelação e Escritura)',
      startParagraph: 50,
      endParagraph: 141,
      themes: ['Revelação', 'Tradição', 'Escritura', 'Bíblia', 'Magistério'],
      vaticanPath: 'p1s1c2_50-141_po.html',
    ),
    CicTopicSection(
      id: 'p1s1c3',
      partTitle: 'Primeira Parte — A Profissão da Fé',
      title: 'A resposta do homem a Deus: «Creio»',
      startParagraph: 142,
      endParagraph: 184,
      themes: ['Fé', 'Creio', 'Obediência da fé', 'Igreja'],
      vaticanPath: 'p1s1c3_142-184_po.html',
    ),
    CicTopicSection(
      id: 'p1s2',
      partTitle: 'Primeira Parte — A Profissão da Fé',
      title: 'Os Símbolos da Fé (Credo)',
      startParagraph: 185,
      endParagraph: 197,
      themes: ['Credo', 'Símbolo dos Apóstolos', 'Niceno-Constantinopolitano'],
      vaticanPath: 'p1s2_185-197_po.html',
    ),
    CicTopicSection(
      id: 'p1s2c1',
      partTitle: 'Primeira Parte — A Profissão da Fé',
      title: 'Creio em Deus Pai — Trindade, Criação e Queda',
      startParagraph: 198,
      endParagraph: 421,
      themes: ['Credo', 'Trindade', 'Criação', 'Anjos', 'Homem', 'Pecado original'],
      vaticanPath: 'p1s2c1_198-421_po.html',
    ),
    CicTopicSection(
      id: 'p1s2c2',
      partTitle: 'Primeira Parte — A Profissão da Fé',
      title: 'Creio em Jesus Cristo — Encarnação, Paixão e Ressurreição',
      startParagraph: 422,
      endParagraph: 682,
      themes: ['Credo', 'Jesus Cristo', 'Encarnação', 'Maria', 'Paixão', 'Ressurreição'],
      vaticanPath: 'p1s2cap2_422-682_po.html',
    ),
    CicTopicSection(
      id: 'p1s2c3',
      partTitle: 'Primeira Parte — A Profissão da Fé',
      title: 'Creio no Espírito Santo — Igreja, Maria e Vida Eterna',
      startParagraph: 683,
      endParagraph: 1065,
      themes: [
        'Credo',
        'Espírito Santo',
        'Igreja',
        'Maria',
        'Comunhão dos Santos',
        'Purgatório',
        'Céu',
        'Vida Eterna',
      ],
      vaticanPath: 'p1s2cap3_683-1065_po.html',
    ),
    // Segunda Parte — A Celebração do Mistério Cristão
    CicTopicSection(
      id: 'p2s1c1a',
      partTitle: 'Segunda Parte — A Celebração do Mistério Cristão',
      title: 'A Economia Sacramental',
      startParagraph: 1066,
      endParagraph: 1075,
      themes: ['Liturgia', 'Sacramentos', 'Mistério Pascal'],
      vaticanPath: 'p2s1cap1_1066-1075_po.html',
    ),
    CicTopicSection(
      id: 'p2s1c1b',
      partTitle: 'Segunda Parte — A Celebração do Mistério Cristão',
      title: 'O Mistério Pascal no tempo da Igreja',
      startParagraph: 1076,
      endParagraph: 1134,
      themes: ['Liturgia', 'Trindade', 'Sacramentos'],
      vaticanPath: 'p2s1cap1_1076-1134_po.html',
    ),
    CicTopicSection(
      id: 'p2s1c2',
      partTitle: 'Segunda Parte — A Celebração do Mistério Cristão',
      title: 'A celebração sacramental do Mistério Pascal',
      startParagraph: 1135,
      endParagraph: 1209,
      themes: ['Liturgia', 'Ano Litúrgico', 'Domingo', 'Imagens sagradas'],
      vaticanPath: 'p2s1cap2_1135-1209_po.html',
    ),
    CicTopicSection(
      id: 'p2s2c1',
      partTitle: 'Segunda Parte — A Celebração do Mistério Cristão',
      title: 'Sacramentos da Iniciação Cristã: Batismo, Crisma e Eucaristia',
      startParagraph: 1210,
      endParagraph: 1419,
      themes: ['Sacramentos', 'Batismo', 'Crisma', 'Confirmação', 'Eucaristia', 'Missa'],
      vaticanPath: 'p2s2cap1_1210-1419_po.html',
    ),
    CicTopicSection(
      id: 'p2s2c2',
      partTitle: 'Segunda Parte — A Celebração do Mistério Cristão',
      title: 'Sacramentos de Cura: Penitência e Unção dos Enfermos',
      startParagraph: 1420,
      endParagraph: 1532,
      themes: ['Sacramentos', 'Confissão', 'Penitência', 'Indulgências', 'Unção dos Enfermos'],
      vaticanPath: 'p2s2cap1_1420-1532_po.html',
    ),
    CicTopicSection(
      id: 'p2s2c3',
      partTitle: 'Segunda Parte — A Celebração do Mistério Cristão',
      title: 'Sacramentos a serviço da Comunhão: Ordem e Matrimônio',
      startParagraph: 1533,
      endParagraph: 1666,
      themes: ['Sacramentos', 'Ordem', 'Sacerdócio', 'Matrimônio', 'Família'],
      vaticanPath: 'p2s2cap3_1533-1666_po.html',
    ),
    CicTopicSection(
      id: 'p2s2c4',
      partTitle: 'Segunda Parte — A Celebração do Mistério Cristão',
      title: 'Sacramentais e Exéquias cristãs',
      startParagraph: 1667,
      endParagraph: 1690,
      themes: ['Liturgia', 'Sacramentais', 'Bênçãos', 'Exéquias'],
      vaticanPath: 'p2s2cap4_1667-1690_po.html',
    ),
    // Terceira Parte — A Vida em Cristo
    CicTopicSection(
      id: 'p3intr',
      partTitle: 'Terceira Parte — A Vida em Cristo',
      title: 'A vocação do homem: a vida no Espírito',
      startParagraph: 1691,
      endParagraph: 1698,
      themes: ['Moral', 'Vida em Cristo', 'Vocação'],
      vaticanPath: 'p3-intr_1691-1698_po.html',
    ),
    CicTopicSection(
      id: 'p3s1c1',
      partTitle: 'Terceira Parte — A Vida em Cristo',
      title: 'Dignidade da pessoa humana: Liberdade, Consciência, Virtudes e Pecado',
      startParagraph: 1699,
      endParagraph: 1876,
      themes: ['Bem-aventuranças', 'Liberdade', 'Consciência', 'Virtudes', 'Pecado'],
      vaticanPath: 'p3s1cap1_1699-1876_po.html',
    ),
    CicTopicSection(
      id: 'p3s1c2',
      partTitle: 'Terceira Parte — A Vida em Cristo',
      title: 'A comunidade humana: Sociedade, Autoridade e Justiça Social',
      startParagraph: 1877,
      endParagraph: 1948,
      themes: ['Sociedade', 'Bem comum', 'Justiça social', 'Solidariedade'],
      vaticanPath: 'p3s1cap2_1877-1948_po.html',
    ),
    CicTopicSection(
      id: 'p3s1c3',
      partTitle: 'Terceira Parte — A Vida em Cristo',
      title: 'A Lei, a Graça e os Preceitos da Igreja',
      startParagraph: 1949,
      endParagraph: 2051,
      themes: ['Lei moral', 'Graça', 'Justificação', 'Preceitos da Igreja'],
      vaticanPath: 'p3s1cap3_1949-2051_po.html',
    ),
    CicTopicSection(
      id: 'p3s2intr',
      partTitle: 'Terceira Parte — A Vida em Cristo',
      title: 'Os Dez Mandamentos — Introdução',
      startParagraph: 2052,
      endParagraph: 2082,
      themes: ['Mandamentos', 'Decálogo', 'Moral'],
      vaticanPath: 'p3s2-intr_2052-2082_po.html',
    ),
    CicTopicSection(
      id: 'p3s2c1',
      partTitle: 'Terceira Parte — A Vida em Cristo',
      title: '«Amarás o Senhor teu Deus» (1º ao 3º Mandamento)',
      startParagraph: 2083,
      endParagraph: 2195,
      themes: ['Mandamentos', 'Adoração', 'Domingo', 'Amor a Deus'],
      vaticanPath: 'p3s2cap1_2083-2195_po.html',
    ),
    CicTopicSection(
      id: 'p3s2c2',
      partTitle: 'Terceira Parte — A Vida em Cristo',
      title: '«Amarás o teu próximo como a ti mesmo» (4º ao 10º Mandamento)',
      startParagraph: 2196,
      endParagraph: 2557,
      themes: ['Mandamentos', 'Família', 'Vida', 'Castidade', 'Justiça', 'Verdade'],
      vaticanPath: 'p3s2cap2_2196-2557_po.html',
    ),
    // Quarta Parte — A Oração Cristã
    CicTopicSection(
      id: 'p4intr',
      partTitle: 'Quarta Parte — A Oração Cristã',
      title: 'A oração na vida cristã — Introdução',
      startParagraph: 2558,
      endParagraph: 2565,
      themes: ['Oração', 'Espiritualidade'],
      vaticanPath: 'p4-intr_2558-2565_po.html',
    ),
    CicTopicSection(
      id: 'p4s1c1',
      partTitle: 'Quarta Parte — A Oração Cristã',
      title: 'A revelação da oração e suas formas',
      startParagraph: 2566,
      endParagraph: 2649,
      themes: ['Oração', 'Adoração', 'Petição', 'Intercessão', 'Louvor'],
      vaticanPath: 'p4s1cap1_2566-2649_po.html',
    ),
    CicTopicSection(
      id: 'p4s1c2',
      partTitle: 'Quarta Parte — A Oração Cristã',
      title: 'A tradição da oração — Fontes e Guias',
      startParagraph: 2650,
      endParagraph: 2696,
      themes: ['Oração', 'Escritura', 'Liturgia', 'Maria', 'Santos'],
      vaticanPath: 'p4s1cap2_2650-2696_po.html',
    ),
    CicTopicSection(
      id: 'p4s1c3',
      partTitle: 'Quarta Parte — A Oração Cristã',
      title: 'A vida e o combate da oração',
      startParagraph: 2697,
      endParagraph: 2758,
      themes: ['Oração', 'Meditação', 'Contemplação', 'Combate espiritual'],
      vaticanPath: 'p4s1cap3_2697-2758_po.html',
    ),
    CicTopicSection(
      id: 'p4s2',
      partTitle: 'Quarta Parte — A Oração Cristã',
      title: 'A Oração do Senhor: «Pai Nosso» (Sete petições)',
      startParagraph: 2759,
      endParagraph: 2865,
      themes: ['Oração', 'Pai Nosso', 'Sete petições'],
      vaticanPath: 'p4s2_2759-2865_po.html',
    ),
  ];

  /// Busca por número de parágrafo (1–2865) ou por tema/título.
  static List<CicTopicSection> filter(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return sections;

    final paragraphMatch = RegExp(r'^(?:§|#)?\s*(\d{1,4})$').firstMatch(trimmed);
    if (paragraphMatch != null) {
      final number = int.parse(paragraphMatch[1]!);
      return sections
          .where((section) => section.containsParagraph(number))
          .toList();
    }

    final normalized = normalizeForSearch(trimmed);
    return sections.where((section) {
      final haystack = normalizeForSearch(
        '${section.partTitle} ${section.title} ${section.themes.join(' ')} '
        '${section.paragraphRangeLabel}',
      );
      return haystack.contains(normalized);
    }).toList();
  }
}

/// Guia de consulta do Catecismo da Igreja Católica (CIC) por temas,
/// parágrafos (§ 1–2865), busca e favoritos, abrindo o texto oficial no site
/// do Vaticano sem copiar conteúdo protegido.
class CicGuideScreen extends StatefulWidget {
  const CicGuideScreen({super.key, required this.settings});

  final AppSettingsController settings;

  @override
  State<CicGuideScreen> createState() => _CicGuideScreenState();
}

class _CicGuideScreenState extends State<CicGuideScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _onlyFavorites = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyQuery(String value) {
    setState(() {
      _query = value;
      if (_searchController.text != value) {
        _searchController.text = value;
        _searchController.selection = TextSelection.collapsed(
          offset: value.length,
        );
      }
    });
  }

  void _openOfficialPage({required String title, required Uri url}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OfficialVaticanScreen(title: title, url: url),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Catecismo da Igreja Católica')),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) {
          final filtered = CicCatalog.filter(_query).where((section) {
            if (!_onlyFavorites) return true;
            return widget.settings.isCicSectionFavorite(section.id);
          }).toList();

          final favCount = widget.settings.favoriteCicSections.length;
          final parsedParagraph = RegExp(
            r'^(?:§|#)?\s*(\d{1,4})$',
          ).firstMatch(_query.trim());
          final paragraphNum = parsedParagraph != null
              ? int.tryParse(parsedParagraph[1]!)
              : null;

          // Agrupa mantendo a ordem oficial das 4 Partes + Prólogo.
          final grouped = <String, List<CicTopicSection>>{};
          for (final sec in filtered) {
            grouped.putIfAbsent(sec.partTitle, () => []).add(sec);
          }

          return LiturgicalPage(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LiturgicalIcon(Icons.account_balance_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Catecismo da Igreja Católica (CIC)',
                                  style: theme.textTheme.titleLarge,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Consulte por temas e parágrafos (§ 1 a 2865), '
                                  'com busca, favoritos e acesso direto ao texto '
                                  'oficial da Santa Sé.',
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
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => _openOfficialPage(
                              title: 'CIC — Índice Oficial',
                              url: CicCatalog.indexUri,
                            ),
                            icon: const Icon(Icons.menu_book_outlined),
                            label: const Text('Índice oficial (Vaticano)'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _openOfficialPage(
                              title: 'Compêndio do CIC',
                              url: CicCatalog.compendiumUri,
                            ),
                            icon: const Icon(Icons.auto_stories_outlined),
                            label: const Text('Compêndio do CIC'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('cic_search_field'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText:
                      'Buscar por parágrafo (ex.: 1324) ou tema (ex.: Eucaristia)',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Limpar busca',
                          onPressed: () => _applyQuery(''),
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  FilterChip(
                    key: const Key('cic_favorites_filter'),
                    avatar: Icon(
                      _onlyFavorites ? Icons.star : Icons.star_border,
                      size: 18,
                    ),
                    selected: _onlyFavorites,
                    label: Text(
                      favCount > 0 ? 'Favoritos ($favCount)' : 'Favoritos',
                    ),
                    onSelected: (selected) {
                      setState(() => _onlyFavorites = selected);
                    },
                  ),
                  for (final topic in CicCatalog.quickThemes)
                    ChoiceChip(
                      key: Key('cic_topic_$topic'),
                      visualDensity: VisualDensity.compact,
                      selected:
                          normalizeForSearch(_query) ==
                          normalizeForSearch(topic),
                      label: Text(topic),
                      onSelected: (selected) {
                        _applyQuery(selected ? topic : '');
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (paragraphNum != null && filtered.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'O parágrafo § $paragraphNum encontra-se na seção abaixo:',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (filtered.isEmpty)
                EmptyStateView(
                  title: _onlyFavorites
                      ? 'Nenhum tema favoritado ainda'
                      : 'Nenhuma seção encontrada',
                  message: _onlyFavorites
                      ? 'Toque na estrela em qualquer seção do CIC para salvar '
                            'seus temas e parágrafos favoritos.'
                      : 'Nenhum resultado para "$_query". Tente um número entre '
                            '1 e 2865 ou um tema como Eucaristia, Maria ou Oração.',
                )
              else
                for (final entry in grouped.entries) ...[
                  LiturgicalHeading(entry.key),
                  const SizedBox(height: 8),
                  for (final section in entry.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _CicSectionCard(
                        section: section,
                        isFavorite: widget.settings.isCicSectionFavorite(
                          section.id,
                        ),
                        onToggleFavorite: () =>
                            widget.settings.toggleCicSectionFavorite(
                              section.id,
                            ),
                        onOpen: () => _openOfficialPage(
                          title: '${section.paragraphRangeLabel} • CIC',
                          url: section.officialUri,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _CicSectionCard extends StatelessWidget {
  const _CicSectionCard({
    required this.section,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onOpen,
  });

  final CicTopicSection section;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: InkWell(
        key: Key('cic_section_${section.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      section.paragraphRangeLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    key: Key('cic_fav_${section.id}'),
                    tooltip: isFavorite
                        ? 'Remover dos favoritos'
                        : 'Adicionar aos favoritos',
                    visualDensity: VisualDensity.compact,
                    onPressed: onToggleFavorite,
                    icon: Icon(
                      isFavorite ? Icons.star : Icons.star_border,
                      color: isFavorite
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(section.title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final topic in section.themes)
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
                        topic,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'Ler no site oficial do Vaticano',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Abre páginas oficiais de `vatican.va` dentro do app (WebView no mobile) ou
/// no navegador quando a plataforma não possui WebView embarcada.
class OfficialVaticanScreen extends StatefulWidget {
  const OfficialVaticanScreen({
    super.key,
    required this.title,
    required this.url,
  });

  final String title;
  final Uri url;

  static bool staysInApp(Uri url) {
    const domain = 'vatican.va';
    return (url.scheme == 'https' || url.scheme == 'http') &&
        (url.host == domain || url.host.endsWith('.$domain'));
  }

  @override
  State<OfficialVaticanScreen> createState() => _OfficialVaticanScreenState();
}

class _OfficialVaticanScreenState extends State<OfficialVaticanScreen> {
  WebViewController? _controller;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (WebViewPlatform.instance == null) return;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null && OfficialVaticanScreen.staysInApp(uri)) {
              return NavigationDecision.navigate;
            }
            if (uri != null) {
              unawaited(
                launchUrl(uri, mode: LaunchMode.externalApplication),
              );
            }
            return NavigationDecision.prevent;
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == false) return;
            if (mounted) {
              setState(() {
                _loading = false;
                _failed = true;
              });
            }
          },
        ),
      )
      ..loadRequest(widget.url);
  }

  Future<void> _openExternally() async {
    await launchUrl(widget.url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Abrir no navegador',
            onPressed: _openExternally,
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      bottomNavigationBar: const SiteFooter(bottomBar: true),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final controller = _controller;
    if (controller == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LiturgicalIcon(Icons.public_outlined),
                  const SizedBox(height: 12),
                  Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'O texto oficial do Catecismo da Igreja Católica é '
                    'hospedado pela Santa Sé (vatican.va) e não foi copiado '
                    'para este aplicativo.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('vatican_open_browser_button'),
                    onPressed: _openExternally,
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Abrir página oficial no navegador'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_failed) {
      return ErrorStateView(
        title: 'Não foi possível carregar a página do Vaticano',
        message: 'Verifique sua conexão ou abra o texto diretamente no navegador.',
        onRetry: () {
          setState(() {
            _failed = false;
            _loading = true;
          });
          controller.loadRequest(widget.url);
        },
      );
    }

    return Stack(
      children: [
        WebViewWidget(controller: controller),
        if (_loading) const LinearProgressIndicator(),
      ],
    );
  }
}
