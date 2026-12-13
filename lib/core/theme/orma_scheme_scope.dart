import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'orma_colors.dart';
import 'orma_motion.dart';

/// Rende disponibile ai widget figli lo schema (normale/invertito) attuale.
class OrmaSchemeScope extends InheritedWidget {
  const OrmaSchemeScope({required this.scheme, required super.child, super.key});

  final OrmaScheme scheme;

  static OrmaScheme of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OrmaSchemeScope>()?.scheme ??
      OrmaScheme.normal;

  @override
  bool updateShouldNotify(OrmaSchemeScope old) => old.scheme != scheme;
}

/// Inverte fondo e testo con una transizione secca (200 ms).
class InvertibleSurface extends StatelessWidget {
  const InvertibleSurface({required this.inverted, required this.child, super.key});

  final bool inverted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Icone di sistema scure sul fondo bianco della pausa.
    final overlay = inverted
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: OrmaColors.white,
            systemNavigationBarIconBrightness: Brightness.dark,
          )
        : const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: OrmaColors.black,
            systemNavigationBarIconBrightness: Brightness.light,
          );
    return AnnotatedRegion<SystemUiOverlayStyle>(value: overlay, child: _build(context));
  }

  Widget _build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: inverted ? 1 : 0),
      duration: OrmaMotion.base,
      curve: OrmaMotion.enter,
      builder: (context, t, child) {
        final scheme = OrmaScheme.lerp(OrmaScheme.normal, OrmaScheme.inverted, t);
        return OrmaSchemeScope(
          scheme: scheme,
          child: ColoredBox(
            color: scheme.background,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: scheme.foreground),
              child: IconTheme.merge(
                data: IconThemeData(color: scheme.foreground),
                child: child!,
              ),
            ),
          ),
        );
      },
      child: child,
    );
  }
}
