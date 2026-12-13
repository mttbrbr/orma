import 'package:material_ui/material_ui.dart';

/// Durate e curve delle animazioni: secche e veloci (150–250 ms).
abstract final class OrmaMotion {
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 250);

  /// Entrata decisa, frenata breve.
  static const Curve enter = Curves.easeOutCubic;

  /// Uscita rapida.
  static const Curve exit = Curves.easeInCubic;

  /// Tempo di pressione per mettere in pausa.
  static const holdPause = Duration(milliseconds: 1000);

  /// Tempo di pressione per fermare la corsa (più lungo della pausa).
  static const holdStop = Duration(milliseconds: 1600);
}

/// Transizione di pagina sportiva: breve scorrimento verso l'alto + dissolvenza.
class SnappyPageTransitionsBuilder extends PageTransitionsBuilder {
  const SnappyPageTransitionsBuilder();

  @override
  Duration get transitionDuration => OrmaMotion.base;

  @override
  Duration get reverseTransitionDuration => OrmaMotion.fast;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: OrmaMotion.enter,
      reverseCurve: OrmaMotion.exit,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
