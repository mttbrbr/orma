import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orma/app.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/data/settings/settings.dart';
import 'package:orma/services/recording/run_recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  testWidgets('cambio lingua e impostazioni salvate', (tester) async {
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

    await tester.tap(find.byTooltip('IMPOSTAZIONI'));
    await tester.pumpAndSettle();
    expect(find.text('PAUSA AUTOMATICA'), findsOneWidget);

    await tester.tap(find.text('ENGLISH'));
    await tester.pumpAndSettle();
    expect(find.text('AUTO-PAUSE'), findsOneWidget);
    expect(prefs.getString('language'), 'en');

    await tester.tap(find.text('AUTO-PAUSE'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('auto_pause_enabled'), isFalse);

    await tester.tap(find.text('KM/H'));
    await tester.pumpAndSettle();
    expect(prefs.getString('speed_display'), SpeedDisplay.speed.name);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('HISTORY'), findsOneWidget);
  });

  testWidgets('obiettivo dalla schermata iniziale, salvato per la prossima corsa', (tester) async {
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

    await tester.tap(find.text('+ OBIETTIVO'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DISTANZA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10K'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).last); // ritmo bersaglio
    await tester.pumpAndSettle();
    await tester.tap(find.text('FATTO'));
    await tester.pumpAndSettle();

    expect(find.text('OBIETTIVO  10,00 KM  ·  5\'20"–5\'40"'), findsOneWidget);
    expect(prefs.getString('plan_goal'), 'distance');
    expect(prefs.getDouble('plan_goal_distance_m'), 10000);
    expect(prefs.getBool('plan_target_pace'), isTrue);
  });

  testWidgets('ripetute dal foglio dell\'obiettivo', (tester) async {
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
    await tester.tap(find.text('+ OBIETTIVO'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text('6 ×'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('FATTO'));
    await tester.pumpAndSettle();
    expect(find.text('OBIETTIVO  7 × 400 m / 1:30'), findsOneWidget);
    expect(prefs.getBool('plan_intervals_on'), isTrue);
    expect(prefs.getString('plan_workout'), contains('"n":7'));
  });
}
