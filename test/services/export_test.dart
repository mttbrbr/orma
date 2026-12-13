import 'package:flutter_test/flutter_test.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/services/export/csv_exporter.dart';
import 'package:orma/services/export/gpx_exporter.dart';
import 'package:xml/xml.dart';

Run _run({String id = 'abc', List<TrackPoint>? points}) => Run(
      id: id,
      startedAt: DateTime.utc(2026, 12, 11, 6, 42),
      endedAt: DateTime.utc(2026, 12, 11, 7, 12),
      movingMs: 1525000,
      elapsedMs: 1800000,
      distanceM: 5020,
      maxSpeed: 4.5,
      splits: const [RunSplit(index: 1, distanceM: 1000, durationMs: 300000)],
      updatedAt: DateTime.utc(2026, 12, 11, 7, 12),
      points: points,
    );

TrackPoint _p(int i, int seg) => TrackPoint(
      time: DateTime.utc(2026, 12, 11, 6, 42, i),
      lat: 45.1 + i * 1e-5,
      lng: 9.2,
      altitude: i.isEven ? 120.5 : null,
      accuracy: 4,
      segment: seg,
      movingMs: i * 1000,
      distanceM: i * 3.0,
      heartRate: i == 1 ? 151 : null,
    );

void main() {
  test('GPX valido, un trkseg per tratto, tempi UTC', () {
    final gpx = GpxExporter.build(_run(points: [_p(0, 0), _p(1, 0), _p(2, 1)]));
    final doc = XmlDocument.parse(gpx);
    final root = doc.rootElement;
    expect(root.name.local, 'gpx');
    expect(root.getAttribute('version'), '1.1');
    final segs = doc.findAllElements('trkseg').toList();
    expect(segs.length, 2);
    expect(segs[0].findElements('trkpt').length, 2);
    final first = segs[0].findElements('trkpt').first;
    expect(first.getAttribute('lat'), '45.1000000');
    expect(first.getElement('time')!.innerText, '2026-12-11T06:42:00Z');
    expect(first.getElement('ele')!.innerText, '120.5');
    expect(segs[0].findElements('trkpt').last.getElement('ele'), isNull);
    expect(doc.findAllElements('type').single.innerText, 'running');
    // Battito nell'estensione Garmin, solo dove c'è.
    final hr = doc.findAllElements('hr', namespaceUri: 'http://www.garmin.com/xmlschemas/TrackPointExtension/v1');
    expect(hr.single.innerText, '151');
  });

  test('GPX senza punti resta valido', () {
    expect(() => XmlDocument.parse(GpxExporter.build(_run(points: const []))), returnsNormally);
  });

  test('CSV: intestazione e riepiloghi in ordine cronologico', () {
    final csv = CsvExporter.build([
      _run(id: 'new'),
      _run(id: 'old'),
    ]);
    final lines = csv.trim().split('\r\n');
    expect(lines.first, CsvExporter.header.join(','));
    expect(lines.length, 3);
    final cols = lines[1].split(',');
    expect(cols[2], '5.020');
    expect(cols[3], '0:25:25');
    expect(cols[6], '5:04');
    expect(cols[8], '16.20');
    expect(cols.last, 'old');
  });
}
