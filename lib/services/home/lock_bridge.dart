import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../recording/run_recorder.dart';

/// Ponte con il blocco schermo di Android: durante la corsa l'app può restare
/// visibile sopra il blocco, senza sbloccare il telefono.
class LockBridge {
  static const _channel = MethodChannel('it.mttbrbr.orma/lock');
  static bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void listen(void Function(bool locked)? onLocked) {
    if (!_supported) return;
    _channel.setMethodCallHandler(
      onLocked == null
          ? null
          : (call) async {
              if (call.method == 'locked') onLocked(call.arguments == true);
            },
    );
  }

  /// Mostra (o no) l'app sopra il blocco schermo.
  Future<void> showWhenLocked({required bool enabled}) => _invoke('showWhenLocked', enabled);

  /// Numeri della corsa nella notifica; null la toglie.
  Future<void> updateNotification(Map<String, Object?>? data) => _invoke('notification', data);

  Future<void> _invoke(String method, Object? arguments) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on PlatformException catch (e) {
      debugPrint('blocco schermo: $e');
    } on MissingPluginException {
      // Senza il lato nativo resta il blocco normale.
    }
  }
}

final lockBridgeProvider = Provider<LockBridge>((ref) => LockBridge());

/// true se il telefono è bloccato durante una corsa: si mostrano solo i numeri.
final runLockedProvider = NotifierProvider<RunLocked, bool>(RunLocked.new);

class RunLocked extends Notifier<bool> {
  @override
  bool build() {
    final bridge = ref.watch(lockBridgeProvider);
    final active = ref.watch(runRecorderProvider.select((s) => s.isActive));
    bridge.listen(active ? (locked) => state = locked : null);
    ref.onDispose(() => bridge.listen(null));
    unawaited(bridge.showWhenLocked(enabled: active));
    return false;
  }
}
