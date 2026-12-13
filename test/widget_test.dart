import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:orma/app.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/services/recording/run_recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  testWidgets('la home mostra START e lo storico', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': 'it'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          runRepositoryProvider.overrideWithValue(FakeRunRepository()),
          locationSourceProvider.overrideWithValue(FakeLocationSource()),
        ],
        child: const OrmaApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('START'), findsOneWidget);
    expect(find.text('STORICO'), findsOneWidget);
  });
}
