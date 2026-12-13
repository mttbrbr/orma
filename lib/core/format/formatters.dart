import 'package:intl/intl.dart';

/// Formattazione di tempi, distanze, ritmi e velocità.
abstract final class Fmt {
  /// Placeholder quando il ritmo non è calcolabile.
  static const noPace = '—';

  /// Durata: "m:ss" sotto l'ora, "h:mm:ss" sopra.
  static String duration(int ms) {
    final totalSec = (ms / 1000).floor();
    final h = totalSec ~/ 3600;
    final m = (totalSec % 3600) ~/ 60;
    final s = totalSec % 60;
    final ss = s.toString().padLeft(2, '0');
    if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
    return '$m:$ss';
  }

  /// Ritmo in min/km nel formato 5'07". Oltre 30'/km non ha senso.
  static String pace(double? secPerKm) {
    if (secPerKm == null || !secPerKm.isFinite || secPerKm <= 0 || secPerKm >= 1800) {
      return noPace;
    }
    final total = secPerKm.round();
    final m = total ~/ 60;
    final s = total % 60;
    return "$m'${s.toString().padLeft(2, '0')}\"";
  }

  /// Ritmo leggibile dalla sintesi vocale: (minuti, secondi).
  static (int, int)? paceParts(double? secPerKm) {
    if (secPerKm == null || !secPerKm.isFinite || secPerKm <= 0 || secPerKm >= 1800) {
      return null;
    }
    final total = secPerKm.round();
    return (total ~/ 60, total % 60);
  }

  /// Distanza in km con due decimali, troncata (4,999 km → "4,99").
  static String km(double meters, String locale) {
    final truncated = (meters / 10).floor() / 100;
    return NumberFormat('0.00', locale).format(truncated);
  }

  /// Velocità in km/h con un decimale.
  static String kmh(double? mps, String locale) {
    if (mps == null || !mps.isFinite || mps < 0) return '-';
    return NumberFormat('0.0', locale).format(mps * 3.6);
  }

  /// Data breve per lo storico, es. "gio 11 dic 2026".
  static String date(DateTime d, String locale) =>
      DateFormat.yMMMEd(locale).format(d.toLocal());

  /// Ora di partenza, es. "07:42".
  static String timeOfDay(DateTime d, String locale) =>
      DateFormat.Hm(locale).format(d.toLocal());
}
