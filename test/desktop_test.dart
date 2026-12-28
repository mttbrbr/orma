import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orma/app.dart';
import 'package:orma/data/db/orma_backup.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/features/compare/compare_screen.dart';
import 'package:orma/features/desktop/desktop_home.dart';
import 'package:orma/features/desktop/explorer_map.dart';
import 'package:orma/features/desktop/run_explorer.dart';
import 'package:orma/features/desktop/track_charts.dart';
import 'package:orma/features/history/history_screen.dart';
import 'package:orma/features/history/run_journal.dart';
import 'package:orma/shared/widgets/orma_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Giro ad anello di 2 km in 10 minuti, con battito, cadenza e quota.
Future<void> _add(FakeRunRepository repo, int day, {String? note, int? rpe, bool track = true}) async {
  final s = DateTime.utc(2026, 12, day, 7);
  await repo.upsertSummary(
    Run(
      id: 'r$day',
      startedAt: s,
      endedAt: s.add(const Duration(minutes: 10)),
      movingMs: 600000,
      elapsedMs: 620000,
      distanceM: 2000,
      maxSpeed: 4.2,
      splits: const [
        RunSplit(index: 1, distanceM: 1000, durationMs: 300000),
        RunSplit(index: 2, distanceM: 1000, durationMs: 300000),
      ],
      updatedAt: s,
      note: note,
      rpe: rpe,
    ),
  );
  if (!track) return;
  await repo.appendPoints('r$day', 0, [
    for (var i = 0; i <= 600; i++)
      TrackPoint(
        time: s.add(Duration(seconds: i)),
        lat: 45 + 0.003 * math.sin(2 * math.pi * i / 600),
        lng: 9 + 0.004 * math.cos(2 * math.pi * i / 600),
        speed: 10 / 3,
        altitude: 100 + 10 * math.sin(2 * math.pi * i / 600),
        accuracy: 4,
        segment: 0,
        movingMs: i * 1000,
        distanceM: i * 10 / 3,
        heartRate: 140 + i ~/ 60,
        cadence: 170,
      ),
  ]);
}

Future<void> _pump(
  WidgetTester tester,
  FakeRunRepository repo, {
  String? backupPath,
  Size size = const Size(1280, 820),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'language': 'it'});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        viewerModeProvider.overrideWithValue(true),
        sharedPreferencesProvider.overrideWithValue(prefs),
        runRepositoryProvider.overrideWithValue(repo),
        mapTileSourceProvider.overrideWithValue(FakeTileSource()),
      ],
      child: OrmaApp(home: DesktopHome(backupPath: backupPath)),
    ),
  );
  await tester.pumpAndSettle();
}

Future<TestGesture> _mouse(WidgetTester tester) async {
  final g = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: Offset.zero);
  addTearDown(g.removePointer);
  return g;
}

String _openRun(WidgetTester tester) => tester.widget<RunExplorer>(find.byType(RunExplorer)).runId;

void main() {
  testWidgets('senza corse invita ad aprire un backup', (tester) async {
    await _pump(tester, FakeRunRepository());
    expect(find.text('Nessuna corsa su questo PC.'), findsOneWidget);
    expect(find.text('APRI BACKUP'), findsOneWidget);
  });

  testWidgets('sola lettura: niente eliminazione, diario non modificabile', (tester) async {
    final repo = FakeRunRepository();
    await _add(repo, 1, note: 'vento contro', rpe: 7);
    await _pump(tester, repo);
    expect(find.byType(RunExplorer), findsOneWidget);
    expect(find.text('vento contro'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    expect(find.byType(RunJournal), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('mouse sulla mappa: dati del punto, solo vicino alla traccia', (tester) async {
    final repo = FakeRunRepository();
    await _add(repo, 1);
    await _pump(tester, repo);
    final map = tester.getRect(find.byType(ExplorerMap));
    final mouse = await _mouse(tester);

    await mouse.moveTo(map.center);
    await tester.pump();
    expect(find.byType(PointCard), findsNothing);

    // L'anello è centrato: verso destra si incontra la partenza.
    var x = map.center.dx;
    while (find.byType(PointCard).evaluate().isEmpty && x < map.right) {
      x += 8;
      await mouse.moveTo(Offset(x, map.center.dy + 20));
      await tester.pump();
    }
    expect(find.byType(PointCard), findsOneWidget);
    Finder inCard(String t) => find.descendant(of: find.byType(PointCard), matching: find.text(t));
    expect(inCard("5'00\""), findsOneWidget);
    expect(inCard('12,0'), findsOneWidget);
    expect(inCard('170'), findsOneWidget);
    expect(inCard('BATTITO'), findsOneWidget);
    expect(inCard('QUOTA'), findsOneWidget);

    await mouse.moveTo(const Offset(5, 5));
    await tester.pump();
    expect(find.byType(PointCard), findsNothing);
  });

  testWidgets('mouse su un grafico: stesso punto anche sulla mappa', (tester) async {
    final repo = FakeRunRepository();
    await _add(repo, 1);
    await _pump(tester, repo);
    final charts = tester.getRect(find.byType(TrackCharts));
    final plotMid = (charts.left + TrackCharts.gutter + charts.right - TrackCharts.right) / 2;
    final mouse = await _mouse(tester);
    await mouse.moveTo(Offset(plotMid, charts.center.dy));
    await tester.pump();
    expect(tester.widget<PointCard>(find.byType(PointCard)).index, 300);
    expect(find.descendant(of: find.byType(TrackCharts), matching: find.text('145')), findsOneWidget);
  });

  testWidgets('trascinando su un grafico si analizza un tratto, Esc lo toglie', (tester) async {
    final repo = FakeRunRepository();
    await _add(repo, 1);
    await _pump(tester, repo);
    final charts = tester.getRect(find.byType(TrackCharts));
    final plot = charts.width - TrackCharts.gutter - TrackCharts.right;
    final mouse = await _mouse(tester);
    await mouse.moveTo(Offset(charts.left + TrackCharts.gutter + plot * 0.25, charts.center.dy));
    await mouse.down(Offset(charts.left + TrackCharts.gutter + plot * 0.25, charts.center.dy));
    await mouse.moveBy(Offset(plot * 0.25, 0));
    await mouse.moveBy(Offset(plot * 0.25, 0));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.text('TRATTO 0,50 – 1,50 km'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.textContaining('TRATTO 0,50'), findsNothing);
  });

  testWidgets('clic su un parziale: seleziona quel km', (tester) async {
    final repo = FakeRunRepository();
    await _add(repo, 1);
    await _pump(tester, repo);
    await tester.tap(find.text('5:00').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('TRATTO 1,00 – 2,00'), findsOneWidget);
  });

  testWidgets('elenco: clic, frecce e Ctrl+clic per il confronto', (tester) async {
    final repo = FakeRunRepository();
    for (var d = 1; d <= 3; d++) {
      await _add(repo, d);
    }
    await _pump(tester, repo);
    expect(_openRun(tester), 'r3');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(_openRun(tester), 'r2');
    await tester.tap(find.byType(RunTile).at(2));
    await tester.pumpAndSettle();
    expect(_openRun(tester), 'r1');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.byType(RunTile).first);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(tester.widget<CompareScreen>(find.byType(CompareScreen)).runIds, ['r1', 'r3']);
  });

  testWidgets('corsa senza traccia e finestre piccole: nessun errore', (tester) async {
    final repo = FakeRunRepository();
    await _add(repo, 1, track: false);
    await _pump(tester, repo);
    expect(find.byType(TrackCharts), findsNothing);
    expect(find.text('2,00'), findsWidgets);

    await _add(repo, 2);
    for (final size in const [Size(1920, 1080), Size(1000, 700), Size(1280, 480), Size(420, 800)]) {
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, repo, size: size);
      expect(tester.takeException(), isNull, reason: '$size');
    }
    expect(find.byType(HistoryScreen), findsOneWidget);
  });

  testWidgets('impostazioni: solo lingua, mappa e FC massima', (tester) async {
    await _pump(tester, FakeRunRepository());
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('LINGUA'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.byType(Switch), findsNothing);
    expect(find.text('SALVA BACKUP'), findsNothing);
  });

  testWidgets('corse assenti dal backup: si tolgono solo se confermato', (tester) async {
    final repo = FakeRunRepository()..update = const BackupUpdate(added: 1, updated: 0, missing: ['r2']);
    await _add(repo, 1);
    await _add(repo, 2);

    await _pump(tester, repo, backupPath: 'x.db');
    expect(find.text('1 corsa nuova'), findsOneWidget);
    await tester.tap(find.text('TIENI'));
    await tester.pumpAndSettle();
    expect(repo.runs.keys, ['r1', 'r2']);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, repo, backupPath: 'x.db');
    await tester.tap(find.text('TOGLI DAL PC'));
    await tester.pumpAndSettle();
    expect(repo.runs.keys, ['r1']);
  });
}
