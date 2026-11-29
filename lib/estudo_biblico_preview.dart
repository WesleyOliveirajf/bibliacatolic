import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/widget_previews.dart';

import 'app/app.dart';
import 'data/sources/local_demo_data_source.dart';
import 'data/sources/local_repositories.dart';
import 'data/sources/supabase_bible_repository.dart';
import 'data/sources/supabase_library_repository.dart';

@Preview(name: 'Estudo Bíblico · Desktop', size: Size(1280, 900))
@Preview(name: 'Estudo Bíblico · Celular', size: Size(393, 852))
Widget estudoBiblicoPreview() {
  final bundle = _PreviewAssetBundle();
  final localDataSource = LocalDemoDataSource(bundle: bundle);
  return DefaultAssetBundle(
    bundle: bundle,
    child: EstudoBiblicoApp(
      dependencies: AppDependencies.localDemo(
        dataSource: localDataSource,
        bibleRepository: SupabaseBibleRepository(),
        libraryRepository: SupabaseLibraryRepository(
          localFallback: localDataSource,
        ),
      ),
    ),
  );
}

// The previewer bundles this app's assets under its package name.
class _PreviewAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    final assetKey = key.startsWith('assets/')
        ? 'packages/estudo_biblico/$key'
        : key;
    return rootBundle.load(assetKey);
  }
}
