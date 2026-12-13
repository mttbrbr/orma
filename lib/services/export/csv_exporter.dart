import '../../data/models/run.dart';

/// Riepilogo di tutte le corse in CSV (RFC 4180: virgola come separatore,
/// punto decimale, intestazioni in inglese per i fogli di calcolo).
abstract final class CsvExporter {
  static const header = [
    'date',
    'start_time',
    'distance_km',
    'moving_time',
    'moving_time_s',
    'elapsed_time_s',
    'avg_pace_min_km',
    'avg_speed_kmh',
    'max_speed_kmh',
    'rpe',
    'note',
    'id',
  ];

  static String build(List<Run> runs) {
    final rows = <List<String>>[
      header,
      for (final r in runs.reversed) _row(r),
    ];
    return '${rows.map((r) => r.map(_cell).join(',')).join('\r\n')}\r\n';
  }

  static List<String> _row(Run r) {
    final l = r.startedAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final pace = r.avgPaceSecPerKm;
    return [
      '${l.year}-${two(l.month)}-${two(l.day)}',
      '${two(l.hour)}:${two(l.minute)}',
      (r.distanceM / 1000).toStringAsFixed(3),
      _hms(r.movingMs),
      (r.movingMs / 1000).round().toString(),
      (r.elapsedMs / 1000).round().toString(),
      pace == null ? '' : _ms(pace),
      (r.avgSpeed * 3.6).toStringAsFixed(2),
      (r.maxSpeed * 3.6).toStringAsFixed(2),
      r.rpe?.toString() ?? '',
      r.note ?? '',
      r.id,
    ];
  }

  static String _hms(int ms) {
    final s = (ms / 1000).round();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${s ~/ 3600}:${two((s % 3600) ~/ 60)}:${two(s % 60)}';
  }

  static String _ms(double secPerKm) {
    final s = secPerKm.round();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  static String _cell(String v) =>
      v.contains(RegExp('[",\r\n]')) ? '"${v.replaceAll('"', '""')}"' : v;

  static String fileName(DateTime now) {
    final l = now.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'orma_storico_${l.year}-${two(l.month)}-${two(l.day)}.csv';
  }
}
