import 'package:material_ui/material_ui.dart';

/// Palette di Orma: solo bianco, nero e pochi grigi.
///
/// Nessun colore d'accento: lo stato (in corsa / in pausa) si comunica
/// invertendo fondo e testo. Unica eccezione in corsa: la zona del battito.
abstract final class OrmaColors {
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);

  /// Testo secondario (etichette) su fondo nero.
  static const grey = Color(0xFF8C8C8C);

  /// Linee sottili, divisori, tracce "secondarie" nel confronto.
  static const greyDark = Color(0xFF3A3A3A);

  /// Grigio medio usato per la seconda traccia nel confronto giri.
  static const greyMid = Color(0xFF9A9A9A);

  /// Fondo del battito nelle zone 1–5, con testo nero (stessi colori della
  /// scala sul PC).
  static const hrZones = [
    Color(0xFF00B4FF), // azzurro
    Color(0xFF00E676), // verde
    Color(0xFFFFEA00), // giallo
    Color(0xFFFF9100), // arancio
    Color(0xFFFF1744), // rosso
  ];
}

/// Coppia di colori fondo/primo piano, invertibile.
@immutable
class OrmaScheme {
  const OrmaScheme({
    required this.background,
    required this.foreground,
    required this.secondary,
  });

  /// Normale: fondo nero, testo bianco (corsa attiva, OLED).
  static const normal = OrmaScheme(
    background: OrmaColors.black,
    foreground: OrmaColors.white,
    secondary: OrmaColors.grey,
  );

  /// Invertito: fondo bianco, testo nero (pausa).
  static const inverted = OrmaScheme(
    background: OrmaColors.white,
    foreground: OrmaColors.black,
    secondary: Color(0xFF5C5C5C),
  );

  final Color background;
  final Color foreground;
  final Color secondary;

  static OrmaScheme lerp(OrmaScheme a, OrmaScheme b, double t) => OrmaScheme(
        background: Color.lerp(a.background, b.background, t)!,
        foreground: Color.lerp(a.foreground, b.foreground, t)!,
        secondary: Color.lerp(a.secondary, b.secondary, t)!,
      );
}
