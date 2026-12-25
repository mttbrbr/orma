import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

final stepSourceProvider = Provider<StepSource>((ref) => const SensorStepSource());

/// Passi rilevati dal telefono. Astratta per poterla simulare nei test.
abstract interface class StepSource {
  /// Il contapassi è supportato su questa piattaforma.
  bool get available;

  /// Chiede il permesso "Attività fisica"; se negato la corsa si registra
  /// comunque, senza cadenza.
  Future<void> ensurePermission();

  /// Istante di ogni passo in ms, secondo l'orologio del sensore.
  Stream<int> steps();
}

/// Sensore di passi di Android (StepStream.kt). Su iOS non c'è ancora.
class SensorStepSource implements StepSource {
  const SensorStepSource();

  static const _channel = EventChannel('it.mttbrbr.orma/steps');

  @override
  bool get available => Platform.isAndroid;

  @override
  Future<void> ensurePermission() async {
    if (!available) return;
    if (await Permission.activityRecognition.isDenied) await Permission.activityRecognition.request();
  }

  @override
  Stream<int> steps() =>
      available ? _channel.receiveBroadcastStream().map((t) => t as int) : const Stream.empty();
}
