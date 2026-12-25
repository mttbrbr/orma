import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_motion.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/cadence/step_source.dart';
import '../../services/home/home_bridge.dart';
import '../../services/location/location_source.dart';
import '../../services/recording/run_recorder.dart';
import '../history/history_screen.dart';
import '../history/run_detail_screen.dart';
import '../settings/settings_screen.dart';
import 'active_run_view.dart';
import 'glance_view.dart';
import 'idle_view.dart';
import 'run_providers.dart';

/// Schermata principale: START quando si è fermi, la corsa quando si corre.
class RunScreen extends ConsumerStatefulWidget {
  const RunScreen({super.key});

  @override
  ConsumerState<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends ConsumerState<RunScreen> {
  static const _batteryPromptKey = 'battery_prompt_shown';

  StreamSubscription<String>? _actionSub;

  @override
  void initState() {
    super.initState();
    final bridge = ref.read(homeBridgeProvider);
    _actionSub = bridge.actions.listen((a) => unawaited(_onHomeAction(a)));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkRecovery();
      final action = await bridge.takeLaunchAction();
      if (action != null) await _onHomeAction(action);
    });
  }

  @override
  void dispose() {
    unawaited(_actionSub?.cancel());
    super.dispose();
  }

  /// Scorciatoia "Inizia corsa" o pulsante del widget.
  Future<void> _onHomeAction(String action) async {
    if (action != startRunAction || !mounted) return;
    if (ref.read(runRecorderProvider).isActive) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    await _start();
  }

  // --- Avvio ---

  Future<void> _start() async {
    final l = AppLocalizations.of(context);
    final access = await LocationPermissions.ensure();
    if (!mounted) return;
    if (access != LocationAccess.granted) {
      final (msg, action) = switch (access) {
        LocationAccess.serviceDisabled => (l.locationServiceOff, LocationPermissions.openLocationSettings),
        LocationAccess.deniedForever => (l.locationDeniedForever, LocationPermissions.openAppSettings),
        _ => (l.locationDenied, LocationPermissions.openAppSettings),
      };
      _snack(msg, action: SnackBarAction(label: l.openSettings, onPressed: action));
      return;
    }
    await LocationPermissions.ensureNotifications();
    await ref.read(stepSourceProvider).ensurePermission();
    await _maybeAskBatteryOptimization();
    await ref.read(runRecorderProvider.notifier).start();
  }

  /// Una volta sola: spiega e chiede l'esclusione dall'ottimizzazione
  /// batteria (Android), la causa più comune di GPS interrotto.
  Future<void> _maybeAskBatteryOptimization() async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_batteryPromptKey) ?? false) return;
    if (await LocationPermissions.isIgnoringBatteryOptimizations()) return;
    await prefs.setBool(_batteryPromptKey, true);
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.batteryTitle),
        content: Text(l.batteryBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.notNow)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.continueAction)),
        ],
      ),
    );
    if (ok ?? false) await LocationPermissions.requestIgnoreBatteryOptimizations();
  }

  // --- Stop ---

  Future<void> _stop() async {
    ref.read(glanceModeProvider.notifier).set(false);
    final id = await ref.read(runRecorderProvider.notifier).stop();
    if (!mounted) return;
    if (id == null) {
      _snack(AppLocalizations.of(context).noPointsSaved);
    } else {
      _openDetail(id);
    }
  }

  // --- Recupero dopo chiusura forzata ---

  Future<void> _checkRecovery() async {
    if (ref.read(runRecorderProvider).isActive) return;
    final run = await ref.read(runRepositoryProvider).findInProgress();
    if (run == null || !mounted) return;
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final choice = await showDialog<_Recovery>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(l.recoveryTitle),
        content: Text(
          l.recoveryBody(Fmt.km(run.distanceM, locale), Fmt.duration(run.movingMs)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _Recovery.discard),
            child: Text(l.recoveryDiscard),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _Recovery.save),
            child: Text(l.recoverySave),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _Recovery.resume),
            child: Text(l.resume),
          ),
        ],
      ),
    );
    await _applyRecovery(choice, run);
  }

  Future<void> _applyRecovery(_Recovery? choice, Run run) async {
    final recorder = ref.read(runRecorderProvider.notifier);
    switch (choice) {
      case _Recovery.resume:
        await recorder.restore(run);
      case _Recovery.save:
        final id = await recorder.finalizeRecovered(run);
        if (id != null && mounted) _openDetail(id);
      case _Recovery.discard:
        await ref.read(runRepositoryProvider).deleteRun(run.id);
      case null:
        break;
    }
  }

  // --- Navigazione ---

  void _openDetail(String id) => unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => RunDetailScreen(runId: id)),
        ),
      );

  void _snack(String msg, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), action: action));
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(runRecorderProvider.select((s) => s.isActive));
    final glance = ref.watch(glanceModeProvider);

    final Widget body;
    if (!active) {
      body = IdleView(
        key: const ValueKey('idle'),
        onStart: _start,
        onHistory: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
        ),
        onSettings: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
        ),
      );
    } else if (glance) {
      body = GlanceView(key: const ValueKey('glance'), onStop: _stop);
    } else {
      body = ActiveRunView(key: const ValueKey('active'), onStop: _stop);
    }

    return PopScope(
      // Durante la corsa "indietro" chiuderebbe l'app e fermerebbe la
      // registrazione: si esce solo con STOP.
      canPop: !active,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && active) _snack(AppLocalizations.of(context).backBlocked);
      },
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: OrmaMotion.base,
          switchInCurve: OrmaMotion.enter,
          switchOutCurve: OrmaMotion.exit,
          child: body,
        ),
      ),
    );
  }
}

enum _Recovery { resume, save, discard }
