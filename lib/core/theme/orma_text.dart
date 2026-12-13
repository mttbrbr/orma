import 'package:material_ui/material_ui.dart';

/// Tipografia di Orma.
///
/// Un'unica famiglia condensata (Barlow Condensed, inclusa negli asset così
/// funziona offline). I numeri usano sempre le cifre tabulari, così non
/// "ballano" mentre cambiano.
abstract final class OrmaText {
  static const family = 'BarlowCondensed';

  static const _tabular = [FontFeature.tabularFigures()];

  /// Numero enorme (modalità "a colpo d'occhio", pulsante START).
  static TextStyle hero(double size) => TextStyle(
        fontFamily: family,
        fontWeight: FontWeight.w900,
        fontSize: size,
        height: 0.92,
        letterSpacing: -0.5,
        fontFeatures: _tabular,
      );

  /// Numero grande (statistiche della corsa).
  static const number = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w800,
    fontSize: 56,
    height: 0.95,
    fontFeatures: _tabular,
  );

  /// Numero medio (liste, riepiloghi).
  static const numberSmall = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w800,
    fontSize: 28,
    height: 1,
    fontFeatures: _tabular,
  );

  /// Etichetta maiuscola spaziata (TEMPO, DISTANZA…).
  static const label = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w600,
    fontSize: 14,
    letterSpacing: 1.6,
    height: 1.1,
  );

  /// Titolo di schermata.
  static const title = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 34,
    letterSpacing: 0.5,
    height: 1,
  );

  /// Testo corrente.
  static const body = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w500,
    fontSize: 18,
    height: 1.25,
    fontFeatures: _tabular,
  );
}
