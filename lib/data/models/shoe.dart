import 'package:meta/meta.dart';

/// Un paio di scarpe, con i km da sostituzione.
@immutable
class Shoe {
  const Shoe({
    required this.id,
    required this.name,
    required this.createdAt,
    this.limitKm = 700,
    this.startKm = 0,
    this.retired = false,
  });

  factory Shoe.fromMap(Map<String, Object?> m) => Shoe(
        id: m['id']! as String,
        name: m['name']! as String,
        limitKm: (m['limit_km']! as num).toDouble(),
        startKm: (m['start_km']! as num).toDouble(),
        retired: m['retired'] == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at']! as int, isUtc: true),
      );

  final String id;
  final String name;

  /// Km dopo cui conviene cambiarle.
  final double limitKm;

  /// Km già fatti prima di usarle con Orma.
  final double startKm;

  /// Messe da parte: non compaiono più nella scelta.
  final bool retired;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'limit_km': limitKm,
        'start_km': startKm,
        'retired': retired ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  Shoe copyWith({String? name, double? limitKm, double? startKm, bool? retired}) => Shoe(
        id: id,
        name: name ?? this.name,
        limitKm: limitKm ?? this.limitKm,
        startKm: startKm ?? this.startKm,
        retired: retired ?? this.retired,
        createdAt: createdAt,
      );
}

/// Scarpa con i km percorsi (iniziali + corse registrate).
@immutable
class ShoeUsage {
  const ShoeUsage(this.shoe, {required this.runsDistanceM, required this.runs});

  final Shoe shoe;
  final double runsDistanceM;
  final int runs;

  double get totalKm => shoe.startKm + runsDistanceM / 1000;
  bool get worn => totalKm >= shoe.limitKm;
}
