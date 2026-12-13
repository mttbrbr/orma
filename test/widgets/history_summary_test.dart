import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/features/history/history_summary.dart';
import 'package:orma/l10n/gen/app_localizations.dart';

Run _run(DateTime localStart, double m) => Run(
      id: '$localStart',
      startedAt: localStart.toUtc(),
      endedAt: localStart.toUtc(),
      movingMs: 1500000,
      elapsedMs: 1500000,
      distanceM: m,
      maxSpeed: 4,
      splits: const [],
      updatedAt: localStart.toUtc(),
    );

void main() {
  testWidgets('settimana, mese e grafico delle settimane', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: HistorySummary(
            now: DateTime(2026, 12, 13, 20),
            runs: [
              _run(DateTime(2026, 12, 12, 8), 10500),
              _run(DateTime(2026, 12, 3, 8), 5000),
              _run(DateTime(2026, 11, 20, 8), 8000),
            ],
          ),
        ),
      ),
    );
    expect(find.text('QUESTA SETTIMANA'), findsOneWidget);
    expect(find.text('10,50'), findsOneWidget);
    expect(find.text('DICEMBRE'), findsOneWidget);
    expect(find.text('15,50'), findsOneWidget);
    expect(find.text('50:00 · 2 CORSE'), findsOneWidget);
    expect(find.text('25:00 · SETT. SCORSA 5,00'), findsOneWidget);
    expect(find.text('ULTIME 12 SETTIMANE'), findsOneWidget);
    expect(find.text('MAX 10,50 km'), findsOneWidget);
  });
}
