import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import 'hr_measurement.dart';

/// Una fascia trovata durante la ricerca.
@immutable
class HrDevice {
  const HrDevice({required this.id, required this.name, this.rssi});
  final String id;
  final String name;
  final int? rssi;
}

/// Eventi della fascia collegata.
sealed class HrEvent {
  const HrEvent();
}

class HrConnectionChanged extends HrEvent {
  const HrConnectionChanged({required this.connected});
  final bool connected;
}

class HrReading extends HrEvent {
  const HrReading(this.measurement);
  final HrMeasurement measurement;
}

/// Accesso alle fasce cardio Bluetooth LE (sostituibile nei test).
abstract interface class HeartRateSource {
  /// Chiede i permessi Bluetooth. false se negati o Bluetooth non disponibile.
  Future<bool> ensurePermissions();

  /// Cerca le fasce che pubblicano il servizio Heart Rate. L'elenco cresce
  /// man mano; la ricerca si ferma da sola dopo [timeout].
  Stream<List<HrDevice>> scan({Duration timeout = const Duration(seconds: 15)});

  Future<void> stopScan();

  /// Si collega alla fascia e si ricollega da solo se la connessione cade.
  /// Annullare l'iscrizione allo stream scollega la fascia.
  Stream<HrEvent> connect(String deviceId);
}

class BluetoothHeartRateSource implements HeartRateSource {
  BluetoothHeartRateSource() {
    unawaited(FlutterBluePlus.setLogLevel(LogLevel.none, color: false).catchError((Object _) {}));
  }

  static final _service = Guid(heartRateServiceUuid);
  static final _measurement = Guid(heartRateMeasurementUuid);

  @override
  Future<bool> ensurePermissions() async {
    try {
      if (!await FlutterBluePlus.isSupported) return false;
      if (Platform.isAndroid) {
        final r = await [Permission.bluetoothScan, Permission.bluetoothConnect].request();
        if (r.values.any((s) => !s.isGranted)) return false;
      }
      return true;
    } catch (e) {
      debugPrint('HeartRate: permessi: $e');
      return false;
    }
  }

  @override
  Stream<List<HrDevice>> scan({Duration timeout = const Duration(seconds: 15)}) async* {
    // Le fasce già collegate al telefono non fanno pubblicità: si elencano a parte.
    final found = <String, HrDevice>{};
    try {
      for (final d in await FlutterBluePlus.systemDevices([_service])) {
        found[d.remoteId.str] = HrDevice(id: d.remoteId.str, name: _name(d.platformName, d.remoteId.str));
      }
    } catch (_) {}
    if (found.isNotEmpty) yield found.values.toList();

    await FlutterBluePlus.startScan(withServices: [_service], timeout: timeout);
    await for (final results in FlutterBluePlus.onScanResults) {
      for (final r in results) {
        final name = r.advertisementData.advName.isNotEmpty ? r.advertisementData.advName : r.device.platformName;
        found[r.device.remoteId.str] = HrDevice(id: r.device.remoteId.str, name: _name(name, r.device.remoteId.str), rssi: r.rssi);
      }
      yield found.values.toList();
      if (!FlutterBluePlus.isScanningNow) break;
    }
  }

  static String _name(String name, String id) => name.trim().isEmpty ? id : name.trim();

  @override
  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  @override
  Stream<HrEvent> connect(String deviceId) {
    final device = BluetoothDevice.fromId(deviceId);
    StreamSubscription<BluetoothConnectionState>? stateSub;
    StreamSubscription<List<int>>? valueSub;
    late final StreamController<HrEvent> out;

    Future<void> subscribe() async {
      try {
        final services = await device.discoverServices();
        final c = services
            .where((s) => s.uuid == _service)
            .expand((s) => s.characteristics)
            .where((c) => c.uuid == _measurement)
            .firstOrNull;
        if (c == null) return;
        await valueSub?.cancel();
        valueSub = c.onValueReceived.listen((data) {
          final m = HrMeasurement.parse(data);
          if (m != null && !out.isClosed) out.add(HrReading(m));
        });
        device.cancelWhenDisconnected(valueSub!);
        await c.setNotifyValue(true);
      } catch (e) {
        debugPrint('HeartRate: iscrizione: $e');
      }
    }

    out = StreamController<HrEvent>(
      onListen: () {
        stateSub = device.connectionState.listen((s) {
          final connected = s == BluetoothConnectionState.connected;
          if (!out.isClosed) out.add(HrConnectionChanged(connected: connected));
          if (connected) unawaited(subscribe());
        });
        unawaited(
          device.connect(autoConnect: true, mtu: null).catchError((Object e) {
            debugPrint('HeartRate: connessione: $e');
          }),
        );
      },
      onCancel: () async {
        await stateSub?.cancel();
        await valueSub?.cancel();
        try {
          await device.disconnect();
        } catch (_) {}
        await out.close();
      },
    );
    return out.stream;
  }
}
