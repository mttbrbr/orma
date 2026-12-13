import 'package:meta/meta.dart';

import 'run.dart';

/// Miglior tempo su una distanza e la corsa in cui è stato fatto.
@immutable
class PersonalRecord {
  const PersonalRecord({
    required this.distanceM,
    required this.ms,
    required this.runId,
    required this.startedAt,
  });

  final int distanceM;
  final int ms;
  final String runId;
  final DateTime startedAt;

  double get paceSecPerKm => ms / distanceM;
}

@immutable
class PersonalRecords {
  const PersonalRecords({this.efforts = const [], this.longest});

  /// Un record per distanza, dalla più corta. Mancano le distanze mai corse.
  final List<PersonalRecord> efforts;

  /// Corsa più lunga.
  final Run? longest;

  bool get isEmpty => efforts.isEmpty && longest == null;

  /// Record attuale (ms) per distanza, per l'avviso in corsa.
  Map<int, int> get bestMs => {for (final e in efforts) e.distanceM: e.ms};
}
