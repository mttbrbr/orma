import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_motion.dart';
import '../../core/theme/orma_text.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/location/gps_hub.dart';
import '../../services/location/gps_sample.dart';
import '../../services/recording/run_recorder.dart';
import 'plan_sheet.dart';

enum _GpsState { unknown, off, notAsked, denied, searching, ready }

/// Schermata iniziale: grande START, stato del GPS e ultima corsa.
class IdleView extends ConsumerStatefulWidget {
  const IdleView({
    required this.onStart,
    required this.onHistory,
    required this.onSettings,
    super.key,
  });

  final Future<void> Function() onStart;
  final VoidCallback onHistory;
  final VoidCallback onSettings;

  @override
  ConsumerState<IdleView> createState() => _IdleViewState();
}

class _IdleViewState extends ConsumerState<IdleView> {
  late final GpsHub _hub = ref.read(gpsHubProvider);
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<GpsSample>? _sub;
  _GpsState _gps = _GpsState.unknown;
  GpsSample? _fix;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: _startPreview,
      onHide: _stopPreview,
    );
    _sub = _hub.samples.listen((s) {
      if (!mounted) return;
      setState(() {
        _fix = s;
        _gps = s.accuracy <= 20 ? _GpsState.ready : _GpsState.searching;
      });
    });
    _startPreview();
  }

  /// Anteprima GPS solo se il permesso c'è già (non lo chiede qui).
  Future<void> _startPreview() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) setState(() => _gps = _GpsState.off);
        return;
      }
      final p = await Geolocator.checkPermission();
      // "denied" vale anche per "mai chiesto": il permesso si chiede con START.
      if (p == LocationPermission.denied) {
        if (mounted) setState(() => _gps = _GpsState.notAsked);
        return;
      }
      if (p == LocationPermission.deniedForever) {
        if (mounted) setState(() => _gps = _GpsState.denied);
        return;
      }
    } catch (e) {
      debugPrint('IdleView: $e');
      return;
    }
    if (!mounted || ref.read(runRecorderProvider).isActive) return;
    if (_gps != _GpsState.ready) setState(() => _gps = _GpsState.searching);
    await _hub.setMode(GpsMode.preview);
  }

  void _stopPreview() {
    if (_hub.mode == GpsMode.preview) _hub.setMode(GpsMode.off);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _sub?.cancel();
    _stopPreview();
    super.dispose();
  }

  Future<void> _tapStart() async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      await widget.onStart();
    } finally {
      if (mounted) setState(() => _starting = false);
      // Se la corsa non è partita (permessi negati), riprova l'anteprima.
      if (mounted && !ref.read(runRecorderProvider).isActive) unawaited(_startPreview());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final last = ref.watch(runListProvider).value?.firstOrNull;
    final gpsText = switch (_gps) {
      _GpsState.unknown => '',
      _GpsState.off => l.gpsOff,
      _GpsState.notAsked => l.gpsNeedsPermission,
      _GpsState.denied => l.permissionDenied,
      _GpsState.searching => l.gpsSearching,
      _GpsState.ready => l.gpsAccuracy(_fix!.accuracy.round()),
    };

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'ORMA',
                    style: OrmaText.title.copyWith(letterSpacing: 3),
                    overflow: TextOverflow.clip,
                    softWrap: false,
                  ),
                ),
                TextButton(onPressed: widget.onHistory, child: Text(l.history)),
                IconButton(
                  onPressed: widget.onSettings,
                  tooltip: l.settings,
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
          ),
          const Spacer(flex: 3),
          _StartButton(onTap: _tapStart, label: l.start, busy: _starting),
          const SizedBox(height: 28),
          AnimatedSwitcher(
            duration: OrmaMotion.fast,
            child: Row(
              key: ValueKey(_gps),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_gps == _GpsState.ready || _gps == _GpsState.searching)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _GpsDot(ready: _gps == _GpsState.ready),
                  ),
                Text(gpsText, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const PlanChip(),
          const Spacer(flex: 4),
          if (last != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: GestureDetector(
                onTap: widget.onHistory,
                child: Column(
                  children: [
                    Text(l.lastRun, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
                    const SizedBox(height: 4),
                    Text(
                      '${Fmt.km(last.distanceM, locale)} ${l.distanceUnit}  ·  '
                      '${Fmt.duration(last.movingMs)}  ·  ${Fmt.pace(last.avgPaceSecPerKm)}',
                      style: OrmaText.numberSmall.copyWith(fontSize: 22),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StartButton extends StatefulWidget {
  const _StartButton({required this.onTap, required this.label, required this.busy});
  final VoidCallback onTap;
  final String label;
  final bool busy;

  @override
  State<_StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<_StartButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final size = math.min(screen.width * 0.62, screen.height * 0.4);
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.busy ? null : widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.94 : 1,
          duration: OrmaMotion.fast,
          curve: OrmaMotion.enter,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(color: OrmaColors.white, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: AnimatedOpacity(
              opacity: widget.busy ? 0.4 : 1,
              duration: OrmaMotion.fast,
              child: Text(
                widget.label,
                style: OrmaText.hero(size * 0.3).copyWith(color: OrmaColors.black),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Puntino del GPS: pieno se pronto, lampeggiante se in ricerca.
class _GpsDot extends StatefulWidget {
  const _GpsDot({required this.ready});
  final bool ready;

  @override
  State<_GpsDot> createState() => _GpsDotState();
}

class _GpsDotState extends State<_GpsDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    if (widget.ready) {
      _c.value = 1;
    } else {
      _c.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_GpsDot old) {
    super.didUpdateWidget(old);
    if (widget.ready) {
      _c
        ..stop()
        ..value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.2, end: 1.0).animate(_c),
        child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(color: OrmaColors.white, shape: BoxShape.circle),
        ),
      );
}
