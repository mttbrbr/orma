import 'package:latlong2/latlong.dart';

import '../data/models/track_point.dart';

/// Divide la traccia nei suoi tratti (le pause manuali la spezzano).
List<List<LatLng>> segmentsOf(Iterable<TrackPoint> points) {
  final out = <List<LatLng>>[];
  int? seg;
  for (final p in points) {
    if (p.segment != seg) {
      out.add(<LatLng>[]);
      seg = p.segment;
    }
    out.last.add(LatLng(p.lat, p.lng));
  }
  return out;
}

/// Stili delle tracce: niente colori, solo bianco, grigio e tratteggio.
enum RouteStyle { white, grey, whiteDashed, greyDashed }

/// Una traccia da disegnare.
class RouteLine {
  const RouteLine(this.segments, {this.style = RouteStyle.white});
  final List<List<LatLng>> segments;
  final RouteStyle style;

  Iterable<LatLng> get allPoints => segments.expand((s) => s);
}
