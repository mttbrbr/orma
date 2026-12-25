import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/l10n/gen/app_localizations.dart';
import 'package:orma/services/home/home_bridge.dart';

Run _run(DateTime localStart, double km) => Run(
      id: '$localStart',
      startedAt: localStart.toUtc(),
      endedAt: localStart.toUtc().add(const Duration(minutes: 30)),
      movingMs: 1800000,
      elapsedMs: 1800000,
      distanceM: km * 1000,
      maxSpeed: 4,
      splits: const [],
      updatedAt: localStart.toUtc(),
    );

void main() {
  test('widget: km e corse della settimana, fine settimana', () {
    final now = DateTime(2026, 12, 13, 21);
    final l = lookupAppLocalizations(const Locale('it'));
    final d = weekWidgetData(
      [
        _run(DateTime(2026, 12, 7, 7), 5),
        _run(DateTime(2026, 12, 12, 8), 7.5),
        _run(DateTime(2026, 12, 6, 8), 21), // settimana prima
      ],
      l,
      'it',
      now,
    );
    expect(d['label'], 'QUESTA SETTIMANA');
    expect(d['value'], '12,50');
    expect(d['sub'], '2 CORSE · 1:00:00');
    expect(d['action'], 'CORRI');
    expect(d['weekEnd'], DateTime(2026, 12, 14).millisecondsSinceEpoch);
    // Giorni di corsa: 6, 7 e 12 dicembre (anche la settimana prima).
    expect(d['days'], [
      [epochDay(DateTime(2026, 12, 6)), 21.0],
      [epochDay(DateTime(2026, 12, 7)), 5.0],
      [epochDay(DateTime(2026, 12, 12)), 7.5],
    ]);
    expect(epochDay(DateTime(1970, 1, 2)), 1);
  });

  test('calendario: più corse nello stesso giorno si sommano', () {
    final now = DateTime(2026, 12, 13, 21);
    expect(runDays([_run(DateTime(2026, 12, 13, 7), 3), _run(DateTime(2026, 12, 13, 18), 4.25)], now), [
      [epochDay(DateTime(2026, 12, 13)), 7.25],
    ]);
  });

  test('widget: settimana vuota', () {
    final d = weekWidgetData(const [], lookupAppLocalizations(const Locale('en')), 'en', DateTime(2026, 12, 13));
    expect(d['value'], '0.00');
    expect(d['sub'], '');
    expect(d['action'], 'RUN');
  });
}
