import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/features/history/history_screen.dart';
import 'package:orma/l10n/gen/app_localizations.dart';
import 'package:orma/shared/widgets/orma_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<FakeRunRepository> _seed() async {
  final repo = FakeRunRepository();
  for (var r = 0; r < 3; r++) {
    final start = DateTime.utc(2026, 12, 1 + r, 7);
    final pts = [
      for (var i = 0; i < 400; i++)
        TrackPoint(
          time: start.add(Duration(seconds: i)),
          lat: 45 + i * 3 / 111195,
          lng: 9 + r * 1e-4,
          speed: 3 + r * 0.2,
          accuracy: 5,
          segment: 0,
          movingMs: i * 1000,
          distanceM: i * 3.0,
        ),
    ];
    final run = Run(
      id: 'run$r',
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 7)),
      movingMs: 400000,
      elapsedMs: 420000,
      distanceM: 1197,
      maxSpeed: 3.5,
      splits: const [
        RunSplit(index: 1, distanceM: 1000, durationMs: 333000),
        RunSplit(index: 2, distanceM: 197, durationMs: 67000),
      ],
      updatedAt: start,
    );
    await repo.upsertSummary(run);
    await repo.appendPoints(run.id, 0, pts);
  }
  return repo;
}

Future<void> _pump(WidgetTester tester, FakeRunRepository repo) async {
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
        runRepositoryProvider.overrideWithValue(repo),
        mapTileSourceProvider.overrideWithValue(FakeTileSource()),
      ],
      child: const MaterialApp(
        locale: Locale('it'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: HistoryScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lista, selezione e confronto', (tester) async {
    final repo = await _seed();
    await _pump(tester, repo);

    expect(find.text('1,19'), findsNWidgets(3));
    await tester.longPress(find.text('1,19').first);
    await tester.pumpAndSettle();
    expect(find.text('Seleziona da 2 a 4 corse'), findsOneWidget);

    await tester.tap(find.text('1,19').at(1));
    await tester.pumpAndSettle();
    expect(find.text('CONFRONTA (2)'), findsOneWidget);

    await tester.tap(find.text('CONFRONTA (2)'));
    await tester.pumpAndSettle();
    expect(find.text('CONFRONTO'), findsOneWidget);
    expect(find.text('PARZIALI'), findsOneWidget);
  });

  testWidgets('dettaglio ed eliminazione con conferma', (tester) async {
    final repo = await _seed();
    await _pump(tester, repo);

    await tester.tap(find.text('1,19').first);
    await tester.pumpAndSettle();
    expect(find.text('RITMO MEDIO'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('PARZIALI'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('PARZIALI'), findsOneWidget);

    await tester.tap(find.byTooltip('ELIMINA'));
    await tester.pumpAndSettle();
    expect(find.text('Eliminare la corsa?'), findsOneWidget);
    // Annulla: non elimina.
    await tester.tap(find.text('ANNULLA'));
    await tester.pumpAndSettle();
    expect(repo.runs.length, 3);

    await tester.tap(find.byTooltip('ELIMINA'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'ELIMINA'));
    await tester.pumpAndSettle();
    expect(repo.runs.length, 2);
    expect(find.text('Corsa eliminata.'), findsOneWidget);
    expect(find.text('1,19'), findsNWidgets(2));
  });

  testWidgets('record personali dallo storico, con etichetta nel dettaglio', (tester) async {
    final repo = await _seed();
    await _pump(tester, repo);

    await tester.tap(find.byTooltip('RECORD'));
    await tester.pumpAndSettle();
    expect(find.text('1 KM'), findsOneWidget);
    expect(find.text('5:33'), findsOneWidget);
    expect(find.text('PIÙ LUNGA'), findsOneWidget);

    await tester.tap(find.text('5:33'));
    await tester.pumpAndSettle();
    expect(find.text('RECORD · 1 KM'), findsOneWidget);
  });

  testWidgets('dettaglio: le altre volte sullo stesso percorso', (tester) async {
    final repo = FakeRunRepository();
    for (var r = 0; r < 3; r++) {
      final start = DateTime.utc(2026, 12, 1 + r, 7);
      await repo.upsertSummary(Run(
        id: 'r$r',
        startedAt: start,
        endedAt: start.add(const Duration(minutes: 30)),
        movingMs: 1800000 - r * 60000,
        elapsedMs: 1800000,
        distanceM: 6000,
        maxSpeed: 4,
        splits: const [],
        startLat: 45,
        startLng: 9,
        endLat: 45,
        endLng: 9,
        updatedAt: start,
      ));
    }
    await _pump(tester, repo);
    await tester.tap(find.text('6,00').last); // la più vecchia, la più lenta
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('STESSO PERCORSO · 3 VOLTE'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('STESSO PERCORSO · 3 VOLTE'), findsOneWidget);
    expect(find.text('LA PIÙ VELOCE'), findsOneWidget);
    expect(find.text('2:00 più lenta della volta migliore.'), findsOneWidget);
  });

  testWidgets('diario: sforzo e nota salvati', (tester) async {
    final repo = await _seed();
    await _pump(tester, repo);
    await tester.tap(find.text('1,19').first);
    await tester.pumpAndSettle();
    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('SFORZO'), 300, scrollable: scroll);
    await tester.tap(find.text('7'));
    await tester.pumpAndSettle();
    expect(find.text('Molto duro'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Vento contro');
    await tester.pump(const Duration(seconds: 1));
    final id = repo.runs.keys.firstWhere((k) => repo.runs[k]!.rpe != null);
    expect(repo.runs[id]!.rpe, 7);
    expect(repo.runs[id]!.note, 'Vento contro');
  });
}
