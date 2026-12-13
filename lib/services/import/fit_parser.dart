import 'dart:typed_data';

import 'imported_track.dart';

/// Lettore minimo del formato FIT (Garmin, Coros, Suunto, Wahoo…): legge
/// solo i messaggi "record" (tempo, posizione, quota, battito) e lo sport.
abstract final class FitParser {
  static const _recordMsg = 20;
  static const _sessionMsg = 18;
  static const _sportMsg = 12;

  /// Secondi tra l'epoca Unix e quella FIT (31/12/1989 00:00 UTC).
  static const _fitEpochS = 631065600;

  /// Gradi per "semicerchio" (unità delle coordinate FIT).
  static const _degPerSemicircle = 180 / 2147483648;

  static bool looksLikeFit(Uint8List b) =>
      b.length >= 12 && b[8] == 0x2E && b[9] == 0x46 && b[10] == 0x49 && b[11] == 0x54; // ".FIT"

  static ImportedTrack parse(Uint8List bytes) {
    if (!looksLikeFit(bytes)) throw const ImportFormatException('not a FIT file');
    final data = ByteData.sublistView(bytes);
    final headerSize = bytes[0];
    final dataSize = data.getUint32(4, Endian.little);
    final end = (headerSize + dataSize).clamp(0, bytes.length);
    final defs = <int, _Definition>{};
    final points = <ImportedPoint>[];
    String? sport;
    int? lastTimestamp;
    var i = headerSize;

    while (i < end) {
      final h = bytes[i++];
      if (h & 0x80 != 0) {
        // Intestazione con timestamp compresso: sempre un messaggio di dati.
        final local = (h >> 5) & 0x03;
        final offset = h & 0x1F;
        final def = defs[local];
        if (def == null) throw const ImportFormatException('missing definition');
        int? ts;
        if (lastTimestamp != null) {
          ts = (lastTimestamp & ~0x1F) + offset;
          if (offset < (lastTimestamp & 0x1F)) ts += 0x20;
          lastTimestamp = ts;
        }
        final fields = _read(data, i, def);
        i += def.size;
        if (def.global == _recordMsg) _addPoint(points, fields, ts);
        continue;
      }
      final local = h & 0x0F;
      if (h & 0x40 != 0) {
        // Messaggio di definizione.
        final hasDev = h & 0x20 != 0;
        final endian = bytes[i + 1] == 1 ? Endian.big : Endian.little;
        final global = data.getUint16(i + 2, endian);
        final n = bytes[i + 4];
        i += 5;
        final fields = <_Field>[];
        for (var f = 0; f < n; f++) {
          fields.add(_Field(bytes[i], bytes[i + 1], bytes[i + 2]));
          i += 3;
        }
        var devSize = 0;
        if (hasDev) {
          final nd = bytes[i++];
          for (var f = 0; f < nd; f++) {
            devSize += bytes[i + 1];
            i += 3;
          }
        }
        defs[local] = _Definition(global, endian, fields, devSize);
        continue;
      }
      final def = defs[local];
      if (def == null) throw const ImportFormatException('missing definition');
      if (i + def.size > bytes.length) break;
      final fields = _read(data, i, def);
      i += def.size;
      final ts = fields[253];
      if (ts != null) lastTimestamp = ts;
      switch (def.global) {
        case _recordMsg:
          _addPoint(points, fields, lastTimestamp);
        case _sessionMsg || _sportMsg:
          final s = fields[def.global == _sessionMsg ? 5 : 0];
          if (s != null && sport == null) sport = _sportName(s);
      }
    }
    return ImportedTrack(points, sport: sport);
  }

  static void _addPoint(List<ImportedPoint> out, Map<int, int> f, int? ts) {
    final lat = f[0];
    final lng = f[1];
    if (ts == null || lat == null || lng == null) return;
    final alt = f[78] ?? f[2];
    out.add(ImportedPoint(
      time: DateTime.fromMillisecondsSinceEpoch((ts + _fitEpochS) * 1000, isUtc: true),
      lat: lat * _degPerSemicircle,
      lng: lng * _degPerSemicircle,
      altitude: alt == null ? null : alt / 5 - 500,
      heartRate: f[3],
    ));
  }

  static String _sportName(int s) => switch (s) {
        1 => 'running',
        2 => 'cycling',
        11 => 'walking',
        17 => 'hiking',
        _ => 'other',
      };

  /// Legge i campi interi di un messaggio (solo quelli che servono hanno
  /// dimensione 1, 2 o 4); i valori "non validi" del FIT vengono scartati.
  static Map<int, int> _read(ByteData d, int at, _Definition def) {
    final out = <int, int>{};
    var p = at;
    for (final f in def.fields) {
      final signed = f.baseType & 0x1F;
      int? v;
      switch (f.size) {
        case 1:
          v = signed == 0x01 ? d.getInt8(p) : d.getUint8(p);
          if (v == (signed == 0x01 ? 0x7F : 0xFF)) v = null;
        case 2:
          v = signed == 0x03 ? d.getInt16(p, def.endian) : d.getUint16(p, def.endian);
          if (v == (signed == 0x03 ? 0x7FFF : 0xFFFF)) v = null;
        case 4:
          v = signed == 0x05 ? d.getInt32(p, def.endian) : d.getUint32(p, def.endian);
          if (v == (signed == 0x05 ? 0x7FFFFFFF : 0xFFFFFFFF)) v = null;
      }
      if (v != null) out[f.num] = v;
      p += f.size;
    }
    return out;
  }
}

class _Field {
  const _Field(this.num, this.size, this.baseType);
  final int num;
  final int size;
  final int baseType;
}

class _Definition {
  _Definition(this.global, this.endian, this.fields, int devSize)
      : size = fields.fold(0, (a, f) => a + f.size) + devSize;

  final int global;
  final Endian endian;
  final List<_Field> fields;
  final int size;
}
