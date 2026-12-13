import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/theme/orma_motion.dart';

/// Pulsante circolare da tenere premuto: un anello si riempie attorno e
/// l'azione scatta solo a riempimento completo. Evita i tocchi
/// involontari mentre si corre.
///
/// Vibrazione leggera all'inizio, decisa al completamento. Se si rilascia
/// prima, l'anello torna indietro in 150 ms.
class HoldButton extends StatefulWidget {
  const HoldButton({
    required this.holdDuration,
    required this.onComplete,
    required this.child,
    required this.foreground,
    required this.background,
    required this.semanticLabel,
    this.size = 112,
    this.ringWidth = 7,
    super.key,
  });

  final Duration holdDuration;
  final VoidCallback onComplete;
  final Widget child;

  /// Colore dell'anello e del contenuto.
  final Color foreground;

  /// Colore di riempimento del cerchio.
  final Color background;
  final String semanticLabel;
  final double size;
  final double ringWidth;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.holdDuration,
    reverseDuration: OrmaMotion.fast,
  )..addStatusListener(_onStatus);

  bool _pressed = false;
  bool _fired = false;

  /// Avanzamento dell'anello (0–1), per i test.
  @visibleForTesting
  double get progress => _c.value;

  @override
  void didUpdateWidget(HoldButton old) {
    super.didUpdateWidget(old);
    _c.duration = widget.holdDuration;
  }

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed && _pressed && !_fired) {
      _fired = true;
      Haptics.strong();
      widget.onComplete();
    }
  }

  void _down() {
    if (!mounted) return;
    setState(() => _pressed = true);
    _fired = false;
    Haptics.light();
    _c.forward();
  }

  void _up() {
    // Se l'azione ha sostituito il pulsante (es. pausa → stop), il rilascio
    // arriva a un widget già smontato.
    if (!mounted || !_pressed) return;
    setState(() => _pressed = false);
    if (_fired) {
      // Torna allo stato iniziale dopo il completamento.
      _c.animateTo(0, duration: OrmaMotion.slow, curve: OrmaMotion.exit);
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outer = widget.size + widget.ringWidth * 4;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      onLongPress: widget.onComplete,
      child: Listener(
        onPointerDown: (_) => _down(),
        onPointerUp: (_) => _up(),
        onPointerCancel: (_) => _up(),
        child: SizedBox.square(
          dimension: outer,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) => CustomPaint(
              painter: _RingPainter(
                progress: _c.value,
                color: widget.foreground,
                width: widget.ringWidth,
              ),
              child: child,
            ),
            child: Center(
              child: AnimatedScale(
                scale: _pressed ? 0.93 : 1,
                duration: OrmaMotion.fast,
                curve: OrmaMotion.enter,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.background,
                    shape: BoxShape.circle,
                    border: Border.all(color: widget.foreground, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: IconTheme.merge(
                    data: IconThemeData(color: widget.foreground, size: widget.size * 0.42),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: widget.foreground),
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.width});

  final double progress;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = Offset.zero & size;
    final r = rect.deflate(width / 2);
    canvas
      ..drawArc(
        r,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color.withValues(alpha: 0.18 * math.min(1, progress * 6)),
      )
      ..drawArc(
        r,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.width != width;
}
