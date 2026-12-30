import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/providers.dart';
import 'demo/demo_map.dart';
import 'demo/demo_repository.dart';
import 'features/desktop/desktop_home.dart';
import 'services/sync/nocodb_controller.dart';
import 'shared/widgets/orma_map.dart';

/// Demo nel browser della versione per PC, con corse inventate a Roma.
///
/// Non salva niente nel browser e carica solo file del sito (`web/data`).
/// `?lang=it` o `?lang=en` sceglie la lingua.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final lang = Uri.base.queryParameters['lang'];
  // Preferenze solo in memoria.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    if (lang == 'it' || lang == 'en') 'language': lang!,
    'desktop_palette': 'rainbow',
  });
  final prefs = await SharedPreferences.getInstance();
  final runs = DemoRunRepository.fromJson(await _load('runs') as List<Object?>, DateTime.now());
  final cities = ValueNotifier(const <DemoCity>[]);
  runApp(
    ProviderScope(
      overrides: [
        demoModeProvider.overrideWithValue(true),
        viewerModeProvider.overrideWithValue(true),
        sharedPreferencesProvider.overrideWithValue(prefs),
        runRepositoryProvider.overrideWithValue(runs),
        mapTileSourceProvider.overrideWithValue(DemoMapSource(cities)),
        tokenStoreProvider.overrideWithValue(const _NoToken()),
      ],
      child: const OrmaApp(home: DesktopHome()),
    ),
  );
  // La mappa pesa di più: arriva dopo.
  try {
    final rome = DemoCity.fromJson((await _load('rome') as Map).cast<String, Object?>());
    cities.value = [rome];
  } on Exception catch (e) {
    // Senza mappa la traccia resta su nero.
    debugPrint('Mappa: $e');
  }
}

Future<Object?> _load(String name) async {
  final r = await http.get(Uri.base.resolve('data/$name.json'));
  if (r.statusCode != 200) throw http.ClientException('${r.statusCode}');
  return jsonDecode(utf8.decode(r.bodyBytes));
}

class _NoToken implements TokenStore {
  const _NoToken();

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String? token) async {}
}
