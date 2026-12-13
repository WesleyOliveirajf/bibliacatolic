import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Textos que o Material entrega ao leitor de tela, em português. Sem isto, a
/// página em `pt-BR` anuncia "Back", "Dismiss" ou "Tab 1 of 5".
class PtBrMaterialLocalizations extends DefaultMaterialLocalizations {
  const PtBrMaterialLocalizations();

  static const LocalizationsDelegate<MaterialLocalizations> delegate =
      _PtBrDelegate();

  @override
  String get backButtonTooltip => 'Voltar';

  @override
  String get closeButtonTooltip => 'Fechar';

  @override
  String get clearButtonTooltip => 'Limpar texto';

  @override
  String get deleteButtonTooltip => 'Excluir';

  @override
  String get moreButtonTooltip => 'Mais';

  @override
  String get showMenuTooltip => 'Mostrar menu';

  @override
  String get drawerLabel => 'Menu de navegação';

  @override
  String get searchFieldLabel => 'Buscar';

  @override
  String get modalBarrierDismissLabel => 'Fechar';

  @override
  String get menuDismissLabel => 'Fechar menu';

  @override
  String get bottomSheetLabel => 'Painel inferior';

  @override
  String get scrimLabel => 'Fundo';

  @override
  String scrimOnTapHint(String modalRouteContentName) =>
      'Fechar $modalRouteContentName';

  @override
  String get expandedIconTapHint => 'Recolher';

  @override
  String get collapsedIconTapHint => 'Expandir';

  @override
  String tabLabel({required int tabIndex, required int tabCount}) =>
      'Aba $tabIndex de $tabCount';

  @override
  String remainingTextFieldCharacterCount(int remaining) => switch (remaining) {
    0 => 'Nenhum caractere restante',
    1 => '1 caractere restante',
    _ => '$remaining caracteres restantes',
  };
}

class _PtBrDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _PtBrDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture(const PtBrMaterialLocalizations());

  @override
  bool shouldReload(_PtBrDelegate old) => false;
}
