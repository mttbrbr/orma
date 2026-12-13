import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/db/orma_database.dart';
import 'data/providers.dart';
import 'shared/widgets/orma_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  final (prefs, db, support) = await (
    SharedPreferences.getInstance(),
    OrmaDatabase.open(),
    getApplicationSupportDirectory(),
  ).wait;
  // Le tile della prima versione (senza chiave CARTO) contengono la scritta
  // "API KEY REQUIRED": si scarta quella cache una volta sola.
  final oldTiles = Directory(p.join(support.path, 'tiles'));
  if (oldTiles.existsSync()) await oldTiles.delete(recursive: true);
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        // Cartella non svuotata dal sistema: le zone viste restano offline.
        tileCacheDirProvider.overrideWithValue(p.join(support.path, 'tiles_v2')),
      ],
      child: const OrmaApp(),
    ),
  );
}
