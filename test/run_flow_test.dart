import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:orma/app.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/services/recording/run_recorder.dart';
import 'package:orma/services/recording/run_session.dart';
import 'package:orma/shared/widgets/hold_button.dart';
import 'package:orma/shared/widgets/orma_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';
import 'services/sim.dart';

void main() {
  testWidgets('corsa: start, pausa tenendo premuto, stop', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'language': 'it',
      'auto_pause_enabled': false,
      'voice_enabled': false,
    });
    final prefs = await SharedPreferences.getInstance();
    final repo = FakeRunRepository();
    final gps = FakeLocationSource();
    var now = DateTime.utc(2026, 12, 11, 7);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          runRepositoryProvider.overrideWithValue(repo),
          locationSourceProvider.overrideWithValue(gps),
          mapTileSourceProvider.overrideWithValue(FakeTileSource()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const OrmaApp(),
      ),
    );
    await tester.pump();
    final container = ProviderScope.containerOf(tester.element(find.byType(OrmaApp)));

    // Avvio (i permessi reali si testano sul telefono).
    unawaited(container.read(runRecorderProvider.notifier).start());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('IN CORSA', findRichText: true), findsOneWidget);
    expect(gps.lastBackground, isTrue, reason: 'registrazione con foreground service');

    final sim = GpsSim(start: now);
    for (var i = 0; i < 20; i++) {
      final s = sim.step(3.5);
      now = s.time;
      gps.controller.add(s);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(container.read(runRecorderProvider).points.length, 20);

    // Un tocco breve NON mette in pausa.
    final pauseButton = find.byType(HoldButton);
    var g = await tester.startGesture(tester.getCenter(pauseButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await g.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(container.read(runRecorderProvider).status, RunStatus.running);

    // Tenendo premuto ~1 s si va in pausa.
    g = await tester.startGesture(tester.getCenter(pauseButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 500));
    await g.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(container.read(runRecorderProvider).status, RunStatus.paused);
    expect(find.textContaining('IN PAUSA', findRichText: true), findsOneWidget);
    expect(find.text('RIPRENDI'), findsNothing); // è un'icona con etichetta semantica
    expect(find.byType(HoldButton), findsOneWidget); // STOP

    // 1 s non basta per lo Stop, e rilasciando l'anello torna a zero.
    g = await tester.startGesture(tester.getCenter(find.byType(HoldButton)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(container.read(runRecorderProvider).isActive, isTrue);

    // ~1,6 s sì.
    g = await tester.startGesture(tester.getCenter(find.byType(HoldButton)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(container.read(runRecorderProvider).isActive, isTrue);
    await tester.pump(const Duration(milliseconds: 200));
    await g.up();
    // La cancellazione degli stream completa nella zona reale: si alterna
    // qualche giro del loop reale con i frame simulati.
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(container.read(runRecorderProvider).isActive, isFalse);
    final saved = repo.runs.values.single;
    expect(saved.inProgress, isFalse);
    expect(saved.distanceM, closeTo(19 * 3.5, 1));
    expect(repo.points[saved.id]!.length, 20);
    // Si chiudono i timer di animazione rimasti.
    await tester.pump(const Duration(seconds: 1));
  });
}
