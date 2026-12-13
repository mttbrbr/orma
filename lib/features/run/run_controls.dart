import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_motion.dart';
import '../../core/theme/orma_scheme_scope.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/recording/run_recorder.dart';
import '../../shared/widgets/hold_button.dart';

/// Pulsanti della corsa: in corsa "Pausa" (tieni premuto 1 s); in pausa
/// "Riprendi" (tocco) e "Stop" (tieni premuto 1,6 s).
class RunControls extends ConsumerWidget {
  const RunControls({required this.onStop, this.size = 104, super.key});

  final Future<void> Function() onStop;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = OrmaSchemeScope.of(context);
    final paused = ref.watch(runRecorderProvider.select((s) => s.isPaused));
    final recorder = ref.read(runRecorderProvider.notifier);

    final Widget buttons;
    final String hint;
    if (!paused) {
      hint = l.holdToPause;
      buttons = HoldButton(
        key: const ValueKey('pause'),
        holdDuration: OrmaMotion.holdPause,
        onComplete: recorder.pause,
        foreground: scheme.foreground,
        background: scheme.background,
        semanticLabel: l.pauseAction,
        size: size,
        child: const Icon(Icons.pause_rounded),
      );
    } else {
      hint = l.holdToStop;
      buttons = Row(
        key: const ValueKey('paused'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          HoldButton(
            holdDuration: OrmaMotion.holdStop,
            onComplete: onStop,
            foreground: scheme.foreground,
            background: scheme.background,
            semanticLabel: l.stop,
            size: size,
            child: const Icon(Icons.stop_rounded),
          ),
          SizedBox(width: size * 0.3),
          _TapButton(
            size: size,
            label: l.resume,
            onTap: recorder.resume,
            foreground: scheme.background,
            background: scheme.foreground,
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: OrmaMotion.base,
          switchInCurve: OrmaMotion.enter,
          switchOutCurve: OrmaMotion.exit,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(a), child: child),
          ),
          child: buttons,
        ),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: OrmaMotion.fast,
          child: Text(
            hint,
            key: ValueKey(hint),
            style: OrmaText.label.copyWith(color: scheme.secondary, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _TapButton extends StatefulWidget {
  const _TapButton({
    required this.size,
    required this.label,
    required this.onTap,
    required this.foreground,
    required this.background,
  });

  final double size;
  final String label;
  final VoidCallback onTap;
  final Color foreground;
  final Color background;

  @override
  State<_TapButton> createState() => _TapButtonState();
}

class _TapButtonState extends State<_TapButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    // Stesso ingombro dell'HoldButton (anello incluso) per allineare.
    final outer = widget.size + 7 * 4;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: SizedBox.square(
          dimension: outer,
          child: Center(
            child: AnimatedScale(
              scale: _down ? 0.93 : 1,
              duration: OrmaMotion.fast,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(color: widget.background, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: widget.foreground,
                  size: widget.size * 0.46,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
