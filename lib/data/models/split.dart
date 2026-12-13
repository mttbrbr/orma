import 'package:meta/meta.dart';

/// Parziale di un chilometro (l'ultimo può essere incompleto).
@immutable
class RunSplit {
  const RunSplit({
    required this.index,
    required this.distanceM,
    required this.durationMs,
  });

  factory RunSplit.fromJson(Map<String, Object?> j) => RunSplit(
        index: j['i']! as int,
        distanceM: (j['d']! as num).toDouble(),
        durationMs: j['ms']! as int,
      );

  /// Numero del km, da 1.
  final int index;

  /// Lunghezza del parziale: 1000 m, tranne l'ultimo.
  final double distanceM;

  /// Tempo in movimento impiegato, in ms.
  final int durationMs;

  /// Ritmo del parziale in secondi al km.
  double get paceSecPerKm => durationMs / 1000 / (distanceM / 1000);

  bool get isPartial => distanceM < 999.5;

  Map<String, Object?> toJson() => {'i': index, 'd': distanceM, 'ms': durationMs};

  @override
  bool operator ==(Object other) =>
      other is RunSplit &&
      other.index == index &&
      other.distanceM == distanceM &&
      other.durationMs == durationMs;

  @override
  int get hashCode => Object.hash(index, distanceM, durationMs);

  @override
  String toString() => 'RunSplit($index, ${distanceM.toStringAsFixed(1)} m, $durationMs ms)';
}
