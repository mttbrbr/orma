import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';
import 'data/db/orma_database.dart';
import 'data/providers.dart';
import 'data/settings/settings_repository.dart';
import 'features/desktop/desktop_home.dart';
import 'services/map/tile_cache.dart';
import 'services/sync/file_token_store.dart';
import 'services/sync/nocodb_controller.dart';
import 'shared/widgets/orma_map.dart';

/// Orma per PC: consulta una copia delle corse del telefono, in sola lettura.
///
/// `orma [backup.db]` apre subito il backup indicato.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final support = await getApplicationSupportDirectory();
  await databaseFactoryFfi.setDatabasesPath(support.path);
  final (prefs, db) = await (SharedPreferences.getInstance(), OrmaDatabase.open()).wait;
  final tiles = p.join(support.path, 'tiles_v2');
  final cartoKey = SettingsRepository(prefs).load().cartoKey;
  await TileCache.clean(tiles, hasKey: cartoKey.trim().isNotEmpty);
  runApp(
    ProviderScope(
      overrides: [
        viewerModeProvider.overrideWithValue(true),
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        tokenStoreProvider.overrideWithValue(FileTokenStore(p.join(support.path, 'nocodb_token'))),
        tileCacheDirProvider.overrideWithValue(tiles),
      ],
      child: OrmaApp(home: DesktopHome(backupPath: args.firstOrNull)),
    ),
  );
}
