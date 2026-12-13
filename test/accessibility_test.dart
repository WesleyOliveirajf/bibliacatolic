import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/app/app_settings.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 900);
const _sections = [
  'Hoje',
  'Bíblia',
  'Biblioteca',
  'Orações',
  'Papas',
  'Patrística',
  'História',
];

/// Deixa assets e respostas falsas terminarem. `pumpAndSettle` não serve:
/// há indicadores de progresso que nunca param de animar.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _openApp(
  WidgetTester tester, {
  int tab = 0,
  Size size = _phone,
  AppThemeChoice theme = AppThemeChoice.light,
}) async {
  // Sem limpar, um arquivo pedido por outro teste nunca termina de carregar.
  rootBundle.clear();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    EstudoBiblicoApp(
      initialTab: tab,
      settingsController: AppSettingsController(persist: false)
        ..setThemeChoice(theme),
      dependencies: AppDependencies.localDemo(
        audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _openAssistant(WidgetTester tester, {Size size = _phone}) async {
  await _openApp(tester, size: size);
  await tester.tap(find.byKey(const Key('study_assistant_button')));
  await _settle(tester);
}

Future<void> _ask(
  WidgetTester tester,
  String question,
  Future<http.Response> Function(http.Request) server,
) async {
  await http.runWithClient(() async {
    await tester.enterText(find.byType(TextField), question);
    await tester.tap(find.byTooltip('Enviar pergunta'));
    await _settle(tester);
  }, () => MockClient(server));
}

http.Response _json(int status, Object body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Nós da árvore semântica, que na web vira o HTML lido pelo leitor de tela.
List<SemanticsData> _semantics(WidgetTester tester) {
  final nodes = <SemanticsData>[];
  void visit(SemanticsNode node) {
    if (!node.isInvisible) nodes.add(node.getSemanticsData());
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return nodes;
}

List<String> _headings(WidgetTester tester, int level) => [
  for (final node in _semantics(tester))
    if (node.headingLevel == level) node.label,
];

void main() {
  group('diretrizes em todas as seções', () {
    for (final (index, section) in _sections.indexed) {
      for (final theme in AppThemeChoice.values) {
        testWidgets('$section no celular, tema ${theme.label}', (tester) async {
          final handle = tester.ensureSemantics();
          await _openApp(tester, tab: index, theme: theme);

          // Sem isto, as diretrizes passariam olhando só o carregamento.
          expect(find.byType(CircularProgressIndicator), findsNothing);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          expect(tester.takeException(), isNull);
          handle.dispose();
        });
      }

      testWidgets('$section no computador tem controles nomeados', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _openApp(tester, tab: index, size: _desktop);

        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  });

  testWidgets('o leitor de tela ouve os controles em português', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _openAssistant(tester);

    final spoken = [
      for (final node in _semantics(tester)) '${node.label} ${node.tooltip}',
    ].join('\n');
    expect(spoken, contains('Voltar'));
    expect(spoken, contains('caracteres restantes'));
    expect(spoken, isNot(matches(RegExp(r'Back|remaining|Tab \d of|Dismiss'))));
    handle.dispose();
  });

  group('estrutura semântica', () {
    for (final size in const [_phone, _desktop]) {
      testWidgets(
        'há um menu e uma área principal em ${size.width.toInt()}px',
        (tester) async {
          final handle = tester.ensureSemantics();
          await _openApp(tester, tab: 1, size: size);

          final nodes = _semantics(tester);
          final navigation = nodes.where(
            (node) => node.role == SemanticsRole.navigation,
          );
          final main = nodes.where((node) => node.role == SemanticsRole.main);
          expect(navigation.single.label, 'Navegação principal');
          expect(main.single.label, 'Bíblia');
          handle.dispose();
        },
      );
    }

    for (final (tab, title) in const [
      (0, 'Liturgia de hoje'),
      (4, 'História dos papas'),
      (5, 'Padres da Igreja e Patriarcas'),
    ]) {
      testWidgets('"$title" é o título de nível 1', (tester) async {
        final handle = tester.ensureSemantics();
        await _openApp(tester, tab: tab);

        expect(_headings(tester, 1), [title]);
        handle.dispose();
      });
    }

    testWidgets('subtítulos litúrgicos são de nível 2', (tester) async {
      final handle = tester.ensureSemantics();
      await _openApp(tester, tab: 1);

      expect(_headings(tester, 2), contains('Edições bíblicas'));
      handle.dispose();
    });
  });

  group('assistente de estudos', () {
    testWidgets('o botão do robô é anunciado uma única vez', (tester) async {
      final handle = tester.ensureSemantics();
      await _openApp(tester);

      final button = _semantics(tester)
          .where((node) => node.label.contains('Assistente de estudos'));
      expect(button.single.label, 'Assistente de estudos');
      expect(button.single.hasAction(SemanticsAction.tap), isTrue);
      // Sem foco, o botão sai sem `tabindex` na web.
      expect(button.single.flagsCollection.isFocused, isNot(Tristate.none));
      handle.dispose();
    });

    testWidgets('tem títulos, campo rotulado e controles acessíveis', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _openAssistant(tester);

      expect(_headings(tester, 1), ['Assistente de estudos']);
      expect(_headings(tester, 2), ['Olá, eu sou o assistente de estudos']);
      expect(find.bySemanticsLabel(RegExp('Sua pergunta')), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('anuncia a resposta mais recente, com o autor', (tester) async {
      final handle = tester.ensureSemantics();
      await _openAssistant(tester);

      await _ask(
        tester,
        'Explique a oração',
        (_) async => _json(200, {'answer': 'Primeira resposta.'}),
      );
      await _ask(
        tester,
        'E os sacramentos?',
        (_) async => _json(200, {'answer': 'Segunda resposta.'}),
      );

      final announced = [
        for (final node in _semantics(tester))
          // O contador do campo também é uma região viva, do próprio Material.
          if (node.flagsCollection.isLiveRegion &&
              !node.label.contains('caracteres'))
            node.label,
      ];
      expect(announced, hasLength(1));
      expect(announced.single, startsWith('Assistente: Segunda resposta.'));
      expect(
        find.bySemanticsLabel(RegExp('^Você: E os sacramentos')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('anuncia a espera e depois o erro', (tester) async {
      final handle = tester.ensureSemantics();
      await _openAssistant(tester);
      final pending = Completer<http.Response>();

      await _ask(tester, 'Explique a oração', (_) => pending.future);
      expect(
        find.bySemanticsLabel('Buscando fontes e preparando a resposta'),
        findsOneWidget,
      );

      pending.complete(_json(429, {'error': 'Limite diário atingido.'}));
      await _settle(tester);
      expect(
        find.bySemanticsLabel('Assistente: Limite diário atingido.'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('cabe em tela pequena com fonte a 200%', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final handle = tester.ensureSemantics();
      await _openAssistant(tester, size: const Size(320, 568));

      expect(tester.takeException(), isNull);
      await _ask(
        tester,
        'Explique a oração',
        (_) async => _json(200, {'answer': 'Uma resposta. ' * 40}),
      );
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Enviar pergunta').hitTestable(), findsOneWidget);
      handle.dispose();
    });
  });
}
