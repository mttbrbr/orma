import 'package:meta/meta.dart';

/// Servizio e caratteristica standard Bluetooth "Heart Rate" (GATT).
/// Li usano tutte le fasce cardio (Polar, Coospo, Garmin, Wahoo…).
const heartRateServiceUuid = '180d';
const heartRateMeasurementUuid = '2a37';

/// Una misura del battito (caratteristica 0x2A37).
@immutable
class HrMeasurement {
  const HrMeasurement({required this.bpm, this.contact, this.rrMs = const []});

  final int bpm;

  /// Contatto della fascia con la pelle: null se la fascia non lo dice.
  final bool? contact;

  /// Intervalli RR in millisecondi (se trasmessi).
  final List<double> rrMs;

  /// Decodifica il valore grezzo della caratteristica.
  /// Restituisce null se i dati sono incompleti.
  static HrMeasurement? parse(List<int> data) {
    if (data.length < 2) return null;
    final flags = data[0];
    final wide = flags & 0x01 != 0;
    final contactSupported = flags & 0x04 != 0;
    final energy = flags & 0x08 != 0;
    final rr = flags & 0x10 != 0;
    var i = 1;
    int bpm;
    if (wide) {
      if (data.length < 3) return null;
      bpm = data[1] | (data[2] << 8);
      i = 3;
    } else {
      bpm = data[1];
      i = 2;
    }
    if (energy) i += 2;
    final rrs = <double>[];
    if (rr) {
      while (i + 1 < data.length) {
        rrs.add((data[i] | (data[i + 1] << 8)) * 1000 / 1024);
        i += 2;
      }
    }
    return HrMeasurement(
      bpm: bpm,
      contact: contactSupported ? flags & 0x02 != 0 : null,
      rrMs: rrs,
    );
  }
}
