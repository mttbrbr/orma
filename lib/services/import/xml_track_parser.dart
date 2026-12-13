import 'package:xml/xml.dart';

import 'imported_track.dart';

/// GPX 1.0/1.1 (anche con l'estensione Garmin per il battito) e TCX.
abstract final class XmlTrackParser {
  static ImportedTrack parse(String content) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(content);
    } on XmlException catch (e) {
      throw ImportFormatException('xml: ${e.message}');
    }
    final root = doc.rootElement.name.local;
    return switch (root) {
      'gpx' => _gpx(doc),
      'TrainingCenterDatabase' => _tcx(doc),
      _ => throw ImportFormatException('unknown root $root'),
    };
  }

  static ImportedTrack _gpx(XmlDocument doc) {
    final points = <ImportedPoint>[];
    for (final pt in doc.descendants.whereType<XmlElement>().where((e) => e.name.local == 'trkpt')) {
      final lat = double.tryParse(pt.getAttribute('lat') ?? '');
      final lng = double.tryParse(pt.getAttribute('lon') ?? '');
      final time = DateTime.tryParse(_child(pt, 'time') ?? '');
      if (lat == null || lng == null || time == null) continue;
      points.add(ImportedPoint(
        time: time.toUtc(),
        lat: lat,
        lng: lng,
        altitude: double.tryParse(_child(pt, 'ele') ?? ''),
        heartRate: int.tryParse(_deep(pt, 'hr') ?? ''),
      ));
    }
    final type = doc.descendants.whereType<XmlElement>().where((e) => e.name.local == 'type').firstOrNull;
    return ImportedTrack(_sorted(points), sport: type?.innerText.trim().toLowerCase());
  }

  static ImportedTrack _tcx(XmlDocument doc) {
    final points = <ImportedPoint>[];
    for (final tp in doc.descendants.whereType<XmlElement>().where((e) => e.name.local == 'Trackpoint')) {
      final pos = tp.childElements.where((e) => e.name.local == 'Position').firstOrNull;
      final time = DateTime.tryParse(_child(tp, 'Time') ?? '');
      if (pos == null || time == null) continue;
      final lat = double.tryParse(_child(pos, 'LatitudeDegrees') ?? '');
      final lng = double.tryParse(_child(pos, 'LongitudeDegrees') ?? '');
      if (lat == null || lng == null) continue;
      final hrEl = tp.childElements.where((e) => e.name.local == 'HeartRateBpm').firstOrNull;
      points.add(ImportedPoint(
        time: time.toUtc(),
        lat: lat,
        lng: lng,
        altitude: double.tryParse(_child(tp, 'AltitudeMeters') ?? ''),
        heartRate: hrEl == null ? null : int.tryParse(_child(hrEl, 'Value') ?? ''),
      ));
    }
    final activity = doc.descendants.whereType<XmlElement>().where((e) => e.name.local == 'Activity').firstOrNull;
    return ImportedTrack(_sorted(points), sport: activity?.getAttribute('Sport')?.toLowerCase());
  }

  static String? _child(XmlElement e, String name) =>
      e.childElements.where((c) => c.name.local == name).firstOrNull?.innerText.trim();

  static String? _deep(XmlElement e, String name) =>
      e.descendants.whereType<XmlElement>().where((c) => c.name.local == name).firstOrNull?.innerText.trim();

  static List<ImportedPoint> _sorted(List<ImportedPoint> p) => p..sort((a, b) => a.time.compareTo(b.time));
}
