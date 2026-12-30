import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orma/app.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/features/run/lock_view.dart';
import 'package:orma/services/cadence/step_source.dart';
import 'package:orma/services/heart_rate/heart_rate_monitor.dart';
import 'package:orma/services/heart_rate/heart_rate_source.dart';
import 'package:orma/services/recording/run_recorder.dart';
import 'package:orma/shared/widgets/orma_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';
import 'services/sim.dart';

void main() {
  testWidgets('blocco schermo: numeri solo in corsa, tocchi ignorati', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    const channel = MethodChannel('it.mttbrbr.orma/lock');
    final shown = <Object?>[];
    final notified = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      (call.method == 'notification' ? notified : shown).add(call.arguments);
      return null;
    });
    Future<void> setLocked(bool value) async {
      unawaited(
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall('locked', value)),
          (_) {},
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    SharedPreferences.setMockInitialValues({
      'language': 'it',
      'auto_pause_enabled': false,
      'voice_enabled': false,
      'hr_device_id': 'AA:BB',
      'hr_device_name': 'Fascia',
    });
    final prefs = await SharedPreferences.getInstance();
    final gps = FakeLocationSource();
    final hr = FakeHeartRateSource();
    var now = DateTime.utc(2026, 12, 11, 7);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          runRepositoryProvider.overrideWithValue(FakeRunRepository()),
          locationSourceProvider.overrideWithValue(gps),
          stepSourceProvider.overrideWithValue(FakeStepSource()),
          mapTileSourceProvider.overrideWithValue(FakeTileSource()),
          clockProvider.overrideWithValue(() => now),
          heartRateClockProvider.overrideWithValue(() => now),
          heartRateSourceProvider.overrideWithValue(hr),
        ],
        child: const OrmaApp(),
      ),
    );
    await tester.pump();
    final container = ProviderScope.containerOf(tester.element(find.byType(OrmaApp)));
    final recorder = container.read(runRecorderProvider.notifier);

    // Senza corsa il blocco resta quello normale.
    expect(shown, [false]);
    await setLocked(true);
    expect(find.byType(LockView), findsNothing);

    unawaited(recorder.start());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(shown, [false, true]);
    final sim = GpsSim(start: now);
    for (var i = 0; i < 30; i++) {
      final s = sim.step(3.5);
      now = s.time;
      gps.controller.add(s);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(LockView), findsNothing);

    hr.controller!.add(const HrConnectionChanged(connected: true));
    hr.emit(158);
    await setLocked(true);
    Finder onLock(String text) =>
        find.descendant(of: find.byType(LockView), matching: find.text(text));
    expect(onLock('IN CORSA'), findsOneWidget);
    expect(onLock('RITMO'), findsOneWidget);
    expect(onLock('TELEFONO BLOCCATO'), findsOneWidget);
    expect(onLock('BATTITO · Z4'), findsOneWidget);
    expect(onLock('158'), findsOneWidget);
    // Stessi numeri nella notifica, per quando c'è un'altra app davanti.
    final note = notified.last! as Map<Object?, Object?>;
    expect(note['title'], 'IN CORSA');
    expect(note['running'], true);
    expect(note['paceLabel'], 'RITMO');
    expect(notified.length, lessThan(15));
    expect(tester.takeException(), isNull);

    // Toccare o tenere premuto ovunque non mette in pausa e non ferma.
    for (var y = 60.0; y < 900; y += 60) {
      for (final x in [60.0, 205.0, 350.0]) {
        await tester.tapAt(Offset(x, y));
      }
    }
    final hold = await tester.startGesture(const Offset(205, 800));
    await tester.pump(const Duration(seconds: 3));
    await hold.up();
    await tester.pump();
    expect(container.read(runRecorderProvider).isActive, isTrue);
    expect(container.read(runRecorderProvider).isPaused, isFalse);

    recorder.pause();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(onLock('IN PAUSA'), findsOneWidget);
    expect(onLock('RITMO MEDIO'), findsOneWidget);
    expect((notified.last! as Map<Object?, Object?>)['running'], false);

    await setLocked(false);
    expect(find.byType(LockView), findsNothing);

    // Finita la corsa si torna al blocco normale.
    await setLocked(true);
    unawaited(recorder.stop());
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(LockView), findsNothing);
    expect(shown.last, false);
    expect(notified.last, isNull);
  });
}
