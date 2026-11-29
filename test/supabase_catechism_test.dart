import 'dart:convert';

import 'package:estudo_biblico/app/app.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:estudo_biblico/data/sources/supabase_library_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_tts_engine.dart';

void main() {
  MockClient createMockClient() {
    return MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/rest/v1/text_editions')) {
        return http.Response(
          jsonEncode([
            {
              'id': 'catecismo-sao-pio-x',
              'title': 'Catecismo Maior de São Pio X',
              'language_code': 'pt-BR',
              'text_available': true,
              'license_name': 'Public Domain Mark 1.0 (Domínio Público)',
              'license_url':
                  'https://creativecommons.org/publicdomain/mark/1.0/',
              'source_url':
                  'https://archive.org/details/catecismo-maior-de-sc3a3o-pio-x',
              'source_version': '1905 (994 perguntas)',
              'attribution': 'Papa São Pio X (1905), domínio público.',
              'notes': 'Catecismo histórico em perguntas e respostas.',
            },
            {
              'id': 'catecismo-igreja-catolica',
              'title': 'Catecismo da Igreja Católica',
              'language_code': 'pt',
              'text_available': false,
              'license_name': null,
              'license_url': null,
              'source_url': 'https://www.vatican.va/archive/ccc/index_po.htm',
              'source_version': null,
              'attribution': null,
              'notes': 'Link para o texto oficial no Vaticano.',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/rest/v1/catechism_sections')) {
        return http.Response(
          jsonEncode([
            {
              'edition_id': 'catecismo-sao-pio-x',
              'section_code': 'licao-preliminar',
              'parent_section_code': null,
              'section_order': 1,
              'section_level': 1,
              'title': 'Lição Preliminar',
              'subtitle': 'Da Doutrina Cristã e suas partes principais',
            },
            {
              'edition_id': 'catecismo-sao-pio-x',
              'section_code': 'parte-1',
              'parent_section_code': null,
              'section_order': 2,
              'section_level': 1,
              'title': 'Primeira Parte',
              'subtitle': 'Do Símbolo dos Apóstolos (Credo)',
            },
            {
              'edition_id': 'catecismo-sao-pio-x',
              'section_code': 'parte-1-cap-i',
              'parent_section_code': 'parte-1',
              'section_order': 3,
              'section_level': 2,
              'title': 'Capítulo I — Do “Credo” em geral',
              'subtitle': '',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/rest/v1/catechism_entries')) {
        final queryParams = request.url.queryParameters;
        if (queryParams['entry_number'] == 'eq.1' ||
            (queryParams['or']?.contains('cristão') ?? false)) {
          return http.Response(
            jsonEncode([
              {
                'edition_id': 'catecismo-sao-pio-x',
                'section_code': 'licao-preliminar',
                'entry_number': 1,
                'entry_kind': 'qa',
                'question_text': 'Sois cristão?',
                'body_text': 'Sim, sou cristão pela graça de Deus.',
              },
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode([
            {
              'edition_id': 'catecismo-sao-pio-x',
              'section_code': 'licao-preliminar',
              'entry_number': 1,
              'entry_kind': 'qa',
              'question_text': 'Sois cristão?',
              'body_text': 'Sim, sou cristão pela graça de Deus.',
            },
            {
              'edition_id': 'catecismo-sao-pio-x',
              'section_code': 'licao-preliminar',
              'entry_number': 2,
              'entry_kind': 'qa',
              'question_text': 'Por que dizeis pela graça de Deus?',
              'body_text':
                  'Digo pela graça de Deus porque ser cristão é um dom gratuito.',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('Not found', 404);
    });
  }

  testWidgets(
    'Biblioteca abre Catecismo de São Pio X, pesquisa pergunta e lê com áudio',
    (tester) async {
      final ttsEngine = FakeTtsEngine();
      final libraryRepo = SupabaseLibraryRepository(
        client: createMockClient(),
      );

      await tester.pumpWidget(
        EstudoBiblicoApp(
          initialTab: 2,
          dependencies: AppDependencies.localDemo(
            libraryRepository: libraryRepo,
            audioService: DeviceTtsAudioService(engine: ttsEngine),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Exibe o catecismo disponível no topo.
      expect(find.text('Catecismo Maior de São Pio X'), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('open_catechism_catecismo-sao-pio-x')),
      );
      await tester.pumpAndSettle();

      // Busca direta pelo número 1.
      await tester.enterText(
        find.byKey(const Key('catechism_search_field')),
        '1',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      final hit = find.byKey(const Key('catechism_hit_1'));
      expect(hit, findsOneWidget);
      await tester.tap(hit);
      await tester.pumpAndSettle();

      // Tela de leitura mostra perguntas/respostas e permite ouvir em voz alta.
      expect(find.text('1) Sois cristão?'), findsOneWidget);
      expect(
        find.text('Sim, sou cristão pela graça de Deus.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('audio_listen_button')));
      await tester.pumpAndSettle();
      expect(ttsEngine.spokenTexts, isNotEmpty);
      expect(ttsEngine.spokenTexts.first, contains('Sois cristão?'));
    },
  );

  testWidgets(
    'Guia do CIC busca por parágrafo (1324), tema e salva favoritos',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final libraryRepo = SupabaseLibraryRepository(
        client: createMockClient(),
      );

      await tester.pumpWidget(
        EstudoBiblicoApp(
          initialTab: 2,
          dependencies: AppDependencies.localDemo(
            libraryRepository: libraryRepo,
            audioService: DeviceTtsAudioService(engine: FakeTtsEngine()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final openCic = find.byKey(const Key('open_cic_guide_button'));
      await tester.ensureVisible(openCic);
      await tester.pumpAndSettle();
      await tester.tap(openCic);
      await tester.pumpAndSettle();

      // Busca por parágrafo 1324 -> Sacramentos da Iniciação Cristã (§ 1210–1419).
      await tester.enterText(
        find.byKey(const Key('cic_search_field')),
        '1324',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cic_section_p2s2c1')), findsOneWidget);
      expect(find.byKey(const Key('cic_section_prologo')), findsNothing);

      // Favorita a seção e valida filtro Favoritos.
      await tester.tap(find.byKey(const Key('cic_fav_p2s2c1')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('cic_search_field')), '');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cic_favorites_filter')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cic_section_p2s2c1')), findsOneWidget);
      expect(find.byKey(const Key('cic_section_prologo')), findsNothing);
    },
  );
}
