import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/audio/cloud_tts_engine.dart';
import 'data/audio/device_tts_audio_service.dart';
import 'data/sources/local_repositories.dart';
import 'data/sources/supabase_bible_repository.dart';
import 'data/sources/supabase_library_repository.dart';

void main() {
  // Os assets precisam do binding antes do primeiro quadro.
  WidgetsFlutterBinding.ensureInitialized();
  // Na web o HTML semântico só é gerado se for pedido; assim o leitor de tela
  // encontra títulos, menus e botões sem o usuário precisar ativar nada.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  runApp(
    EstudoBiblicoApp(
      dependencies: AppDependencies.remoteLiturgy(
        bibleRepository: SupabaseBibleRepository(),
        libraryRepository: SupabaseLibraryRepository(),
        audioService: DeviceTtsAudioService(engine: CloudTtsEngine()),
      ),
    ),
  );
}
