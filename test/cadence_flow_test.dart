import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialPageRoute, Navigator, Size;
import 'package:orma/app.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/features/history/run_detail_screen.dart';
import 'package:orma/features/run/idle_view.dart';
import 'package:orma/features/run/run_providers.dart';
import 'package:orma/services/cadence/step_source.dart';
import 'package:orma/services/recording/run_recorder.dart';
import 'package:orma/shared/widgets/orma_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';
import 'services/sim.dart';

void main() {
  testWidgets('cadenza: in corsa, a colpo d\'occhio e nei punti salvati', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'language': 'it',
      'auto_pause_enabled': false,
      'voice_enabled': false,
    });
    final prefs = await SharedPreferences.getInstance();
    final repo = FakeRunRepository();
    final gps = FakeLocationSource();
    final steps = FakeStepSource();
    var now = DateTime.utc(2026, 12, 11, 7);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          runRepositoryProvider.overrideWithValue(repo),
          locationSourceProvider.overrideWithValue(gps),
          stepSourceProvider.overrideWithValue(steps),
          mapTileSourceProvider.overrideWithValue(FakeTileSource()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const OrmaApp(),
      ),
    );
    await tester.pump();
    final container = ProviderScope.containerOf(tester.element(find.byType(OrmaApp)));
    final recorder = container.read(runRecorderProvider.notifier);
    unawaited(recorder.start());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('CADENZA'), findsOneWidget);

    // 3 passi al secondo = 180 al minuto.
    final sim = GpsSim(start: now);
    for (var i = 0; i < 20; i++) {
      final s = sim.step(3.5);
      for (var k = 0; k < 3; k++) {
        steps.controller.add((i * 3 + k) * 1000 ~/ 3);
      }
      now = s.time;
      await tester.pump();
      gps.controller.add(s);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('180'), findsOneWidget);

    container.read(glanceModeProvider.notifier).set(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('CADENZA  180', findRichText: true), findsOneWidget);

    // Da fermi non resta un valore vecchio.
    now = now.add(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 300));
    expect(container.read(runRecorderProvider).cadence, isNull);

    String? id;
    unawaited(recorder.stop().then((v) => id = v));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(steps.controller.hasListener, isFalse);
    expect(repo.points[id]!.first.cadence, isNull);
    expect(repo.points[id]!.last.cadence, 180);

    // Dettaglio dopo la corsa: media, massima e grafico.
    unawaited(
      Navigator.of(tester.element(find.byType(IdleView)))
          .push(MaterialPageRoute<void>(builder: (_) => RunDetailScreen(runId: id!))),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('CADENZA MEDIA'), findsOneWidget);
    expect(find.text('180'), findsNWidgets(2));
  });
}
