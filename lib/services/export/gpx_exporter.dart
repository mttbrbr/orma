import '../../data/models/run.dart';
import '../../data/models/track_point.dart';

/// GPX 1.1 di una corsa: un `<trkseg>` per ogni tratto tra le pause.
/// Compatibile con Strava, Komoot e Google Earth.
abstract final class GpxExporter {
  static String build(Run run) {
    final points = run.points ?? const <TrackPoint>[];
    final name = 'Orma ${_stamp(run.startedAt)}';
    final b = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<gpx version="1.1" creator="Orma" '
        'xmlns="http://www.topografix.com/GPX/1/1" '
        'xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:schemaLocation="http://www.topografix.com/GPX/1/1 '
        'http://www.topografix.com/GPX/1/1/gpx.xsd">',
      )
      ..writeln('  <metadata>')
      ..writeln('    <name>${_esc(name)}</name>')
      ..writeln('    <time>${_iso(run.startedAt)}</time>')
      ..writeln('  </metadata>')
      ..writeln('  <trk>')
      ..writeln('    <name>${_esc(name)}</name>')
      ..writeln('    <type>running</type>');
    int? segment;
    for (final p in points) {
      if (p.segment != segment) {
        if (segment != null) b.writeln('    </trkseg>');
        b.writeln('    <trkseg>');
        segment = p.segment;
      }
      b.write('      <trkpt lat="${p.lat.toStringAsFixed(7)}" lon="${p.lng.toStringAsFixed(7)}">');
      if (p.altitude case final alt?) b.write('<ele>${alt.toStringAsFixed(1)}</ele>');
      b.write('<time>${_iso(p.time)}</time>');
      // Battito con l'estensione Garmin, letta da Strava e dagli altri.
      if (p.heartRate case final hr?) {
        b.write('<extensions><gpxtpx:TrackPointExtension><gpxtpx:hr>$hr</gpxtpx:hr>'
            '</gpxtpx:TrackPointExtension></extensions>');
      }
      b.writeln('</trkpt>');
    }
    if (segment != null) b.writeln('    </trkseg>');
    b
      ..writeln('  </trk>')
      ..writeln('</gpx>');
    return b.toString();
  }

  /// Nome file, es. `orma_2026-12-11_0742.gpx` (ora locale).
  static String fileName(Run run) => 'orma_${_stamp(run.startedAt, file: true)}.gpx';

  static String _iso(DateTime t) {
    final u = t.toUtc();
    return '${u.toIso8601String().split('.').first}Z';
  }

  static String _stamp(DateTime t, {bool file = false}) {
    final l = t.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final date = '${l.year}-${two(l.month)}-${two(l.day)}';
    return file ? '${date}_${two(l.hour)}${two(l.minute)}' : '$date ${two(l.hour)}:${two(l.minute)}';
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
