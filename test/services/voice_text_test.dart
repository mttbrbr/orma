import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:orma/core/coach/run_coach.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/l10n/gen/app_localizations.dart';
import 'package:orma/services/voice/voice_coach.dart';

void main() {
  const split = RunSplit(index: 3, distanceM: 1000, durationMs: 307000);

  test('annuncio in italiano', () {
    final l = lookupAppLocalizations(const Locale('it'));
    expect(
      splitAnnouncement(l, split, 925000),
      '3 chilometri. Tempo: 15 minuti e 25 secondi. '
      "Ritmo dell'ultimo chilometro: 5 minuti e 7 secondi al chilometro.",
    );
  });

  test('annuncio in inglese', () {
    final l = lookupAppLocalizations(const Locale('en'));
    expect(
      splitAnnouncement(l, const RunSplit(index: 1, distanceM: 1000, durationMs: 300000), 3723000),
      '1 kilometer. Time: 1 hour 2 minutes 3 seconds. '
      'Last kilometer pace: 5 minutes per kilometer.',
    );
  });

  test('annuncio di un nuovo record', () {
    final it = lookupAppLocalizations(const Locale('it'));
    expect(recordAnnouncement(it, 5000, 1450000), 'Nuovo record: 5 chilometri in 24 minuti e 10 secondi.');
    expect(recordAnnouncement(it, 1000, 240000), 'Nuovo record: 1 chilometro in 4 minuti.');
    final en = lookupAppLocalizations(const Locale('en'));
    expect(recordAnnouncement(en, 21097, 6000000), 'New record: half marathon in 1 hour 40 minutes.');
  });

  test('annuncio del km con il battito', () {
    final l = lookupAppLocalizations(const Locale('it'));
    expect(
      splitAnnouncement(l, split, 925000, heartRate: 152),
      endsWith('al chilometro. Battito 152.'),
    );
  });

  test('annunci del coach', () {
    final l = lookupAppLocalizations(const Locale('it'));
    expect(
      coachAnnouncement(l, const DistanceAlert(distanceM: 2500, movingMs: 750000, intervalPaceSecPerKm: 290)),
      '2 chilometri e mezzo. Tempo: 12 minuti e 30 secondi. '
      "Ritmo dell'ultimo tratto: 4 minuti e 50 secondi al chilometro.",
    );
    expect(
      coachAnnouncement(
        l,
        const TimeAlert(distanceM: 1000, movingMs: 300000, avgPaceSecPerKm: 300),
        heartRate: 150,
      ),
      '5 minuti. Distanza: 1 chilometro. Ritmo medio: 5 minuti al chilometro. Battito 150.',
    );
    expect(coachAnnouncement(l, const GoalReached()), 'Obiettivo raggiunto!');
    expect(
      coachAnnouncement(l, const PaceOutOfRange(tooSlow: true, paceSecPerKm: 360)),
      'Accelera: ritmo 6 minuti al chilometro.',
    );
  });
}
