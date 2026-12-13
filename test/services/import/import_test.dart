import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/services/import/fit_parser.dart';
import 'package:orma/services/import/imported_track.dart';
import 'package:orma/services/import/run_importer.dart';

import '../../fakes.dart';

/// 600 punti a 1 Hz verso nord a ~3 m/s (≈1,8 km, 10 minuti).
const _n = 600;
final _t0 = DateTime.utc(2026, 11, 3, 6, 30);
double _lat(int i) => 45.4 + i * 3 / 111195;
const _lng = 9.2;

String _gpx() => '''<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1" creator="Strava" xmlns="http://www.topografix.com/GPX/1/1"
  xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">
 <trk><type>running</type><trkseg>
${[for (var i = 0; i < _n; i++) '  <trkpt lat="${_lat(i)}" lon="$_lng"><ele>${100 + i / 20}</ele><time>${_t0.add(Duration(seconds: i)).toIso8601String()}</time><extensions><gpxtpx:TrackPointExtension><gpxtpx:hr>${140 + i % 10}</gpxtpx:hr></gpxtpx:TrackPointExtension></extensions></trkpt>'].join('\n')}
 </trkseg></trk>
</gpx>''';

String _tcx() => '''<?xml version="1.0" encoding="UTF-8"?>
<TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2">
 <Activities><Activity Sport="Running"><Id>${_t0.toIso8601String()}</Id><Lap><Track>
${[for (var i = 0; i < _n; i++) '  <Trackpoint><Time>${_t0.add(Duration(seconds: i)).toIso8601String()}</Time><Position><LatitudeDegrees>${_lat(i)}</LatitudeDegrees><LongitudeDegrees>$_lng</LongitudeDegrees></Position><AltitudeMeters>120</AltitudeMeters><HeartRateBpm><Value>150</Value></HeartRateBpm></Trackpoint>'].join('\n')}
 </Track></Lap></Activity></Activities>
</TrainingCenterDatabase>''';

/// FIT minimo: definizione "record" (timestamp, lat, lng, quota, battito)
/// e un messaggio per punto; ogni 100 punti uno con timestamp compresso.
Uint8List _fit() {
  final body = BytesBuilder();
  void u8(int v) => body.addByte(v & 0xFF);
  void u16(int v) => body.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
  void u32(int v) => body.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());
  void i32(int v) => body.add((ByteData(4)..setInt32(0, v, Endian.little)).buffer.asUint8List());
  int semi(double deg) => (deg * 2147483648 / 180).round();
  final fitT0 = _t0.millisecondsSinceEpoch ~/ 1000 - 631065600;

  // Definizione locale 0 = record (20); con sviluppatore no.
  u8(0x40);
  u8(0);
  u8(0);
  u16(20);
  u8(5);
  for (final f in [
    [253, 4, 0x86],
    [0, 4, 0x85],
    [1, 4, 0x85],
    [2, 2, 0x84],
    [3, 1, 0x02],
  ]) {
    f.forEach(u8);
  }
  // Definizione locale 1 = record senza timestamp (per l'intestazione compressa).
  u8(0x41);
  u8(0);
  u8(0);
  u16(20);
  u8(4);
  for (final f in [
    [0, 4, 0x85],
    [1, 4, 0x85],
    [2, 2, 0x84],
    [3, 1, 0x02],
  ]) {
    f.forEach(u8);
  }
  // Sessione (18) con sport = 1 (corsa).
  u8(0x42);
  u8(0);
  u8(0);
  u16(18);
  u8(1);
  [5, 1, 0x00].forEach(u8);

  for (var i = 0; i < _n; i++) {
    final ts = fitT0 + i;
    if (i % 100 == 50) {
      u8(0x80 | (1 << 5) | (ts & 0x1F));
    } else {
      u8(0x00);
      u32(ts);
    }
    i32(semi(_lat(i)));
    i32(semi(_lng));
    u16(((110 + 500) * 5).round());
    u8(i == 10 ? 0xFF : 150);
  }
  u8(0x02);
  u8(1);

  final data = body.toBytes();
  final header = ByteData(14)
    ..setUint8(0, 14)
    ..setUint8(1, 0x20)
    ..setUint16(2, 2100, Endian.little)
    ..setUint32(4, data.length, Endian.little);
  final out = BytesBuilder()
    ..add(header.buffer.asUint8List(0, 8))
    ..add(ascii.encode('.FIT'))
    ..add([0, 0])
    ..add(data)
    ..add([0, 0]);
  return out.toBytes();
}

void _checkTrack(ImportedTrack t, {required bool hr}) {
  expect(t.points.length, _n);
  expect(t.points.first.time, _t0);
  expect(t.points.last.time, _t0.add(const Duration(seconds: _n - 1)));
  expect(t.points[300].lat, closeTo(_lat(300), 1e-6));
  expect(t.points[300].lng, closeTo(_lng, 1e-6));
  expect(t.sport, 'running');
  if (hr) expect(t.points[300].heartRate, isNotNull);
}

void main() {
  test('GPX: punti, quota, battito, sport', () {
    final t = RunImporter.parse(Uint8List.fromList(utf8.encode(_gpx())));
    _checkTrack(t, hr: true);
    expect(t.points[5].heartRate, 145);
    expect(t.points[20].altitude, 101);
  });

  test('TCX: punti, quota, battito, sport', () {
    final t = RunImporter.parse(Uint8List.fromList(utf8.encode('﻿${_tcx()}')));
    _checkTrack(t, hr: true);
    expect(t.points.first.altitude, 120);
    expect(t.points.first.heartRate, 150);
  });

  test('FIT: record, timestamp compressi, valori non validi', () {
    final t = FitParser.parse(_fit());
    _checkTrack(t, hr: true);
    expect(t.points[50].time, _t0.add(const Duration(seconds: 50)));
    expect(t.points[10].heartRate, isNull);
    expect(t.points[0].altitude, closeTo(110, 0.01));
  });

  test('ricostruzione: distanza, tempo e parziali come in corsa', () {
    final run = RunImporter.build(RunImporter.parse(Uint8List.fromList(utf8.encode(_gpx()))));
    expect(run.inProgress, isFalse);
    expect(run.startedAt, _t0);
    expect(run.distanceM, closeTo(_n * 3, 40));
    expect(run.movingMs, closeTo((_n - 1) * 1000, 15000));
    expect(run.splits.first.distanceM, 1000);
    expect(run.splits.where((s) => s.distanceM == 1000), hasLength(1));
    expect(run.points!.where((p) => p.heartRate != null), isNotEmpty);
  });

  test('importAll: aggiunge, salta doppioni e file illeggibili', () async {
    final repo = FakeRunRepository();
    final gpx = Uint8List.fromList(utf8.encode(_gpx()));
    final r = await RunImporter.importAll(repo, [
      gpx,
      _fit(), // stessa partenza: doppione
      Uint8List.fromList(utf8.encode('ciao')),
    ]);
    expect(r.added, 1);
    expect(r.duplicates, 1);
    expect(r.failed, 1);
    final run = repo.runs.values.single;
    expect(run.inProgress, isFalse);
    expect(repo.points[run.id], hasLength(greaterThan(500)));

    final again = await RunImporter.importAll(repo, [gpx]);
    expect(again.added, 0);
    expect(again.duplicates, 1);
  });

  test('file senza traccia: errore chiaro', () {
    const empty = '<gpx version="1.1"><trk><trkseg></trkseg></trk></gpx>';
    final t = RunImporter.parse(Uint8List.fromList(utf8.encode(empty)));
    expect(t.isEmpty, isTrue);
    expect(() => RunImporter.build(t), throwsA(isA<ImportFormatException>()));
  });
}
