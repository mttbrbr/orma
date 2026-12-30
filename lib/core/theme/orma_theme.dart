import 'package:material_ui/material_ui.dart';

import 'orma_colors.dart';
import 'orma_motion.dart';
import 'orma_text.dart';

/// Tema globale: nero puro, testo bianco, nessun accento.
abstract final class OrmaTheme {
  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: OrmaColors.white,
      onPrimary: OrmaColors.black,
      secondary: OrmaColors.white,
      onSecondary: OrmaColors.black,
      error: OrmaColors.white,
      onError: OrmaColors.black,
      surface: OrmaColors.black,
      onSurface: OrmaColors.white,
      onSurfaceVariant: OrmaColors.grey,
      outline: OrmaColors.greyDark,
      outlineVariant: OrmaColors.greyDark,
      surfaceContainerHighest: Color(0xFF111111),
      surfaceContainerHigh: Color(0xFF0C0C0C),
      surfaceContainer: Color(0xFF080808),
      surfaceContainerLow: Color(0xFF050505),
      surfaceContainerLowest: OrmaColors.black,
      inverseSurface: OrmaColors.white,
      onInverseSurface: OrmaColors.black,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: OrmaColors.black,
      canvasColor: OrmaColors.black,
      fontFamily: OrmaText.family,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(
            fontFamily: OrmaText.family,
            bodyColor: OrmaColors.white,
            displayColor: OrmaColors.white,
          )
          .copyWith(
            // Colore esplicito: nel browser il testo senza colore è nero.
            bodyLarge: OrmaText.body.copyWith(color: OrmaColors.white),
            bodyMedium: OrmaText.body.copyWith(fontSize: 16, color: OrmaColors.white),
            titleLarge: OrmaText.title.copyWith(color: OrmaColors.white),
            labelLarge: OrmaText.label,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: OrmaColors.black,
        foregroundColor: OrmaColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: OrmaText.title.copyWith(color: OrmaColors.white),
      ),
      dividerTheme: const DividerThemeData(
        color: OrmaColors.greyDark,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? OrmaColors.black
              : OrmaColors.grey,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? OrmaColors.white
              : OrmaColors.black,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? OrmaColors.white
              : OrmaColors.greyDark,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: OrmaColors.black,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: OrmaColors.white, width: 1.5),
        ),
        titleTextStyle: OrmaText.title.copyWith(color: OrmaColors.white),
        contentTextStyle: OrmaText.body,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: OrmaColors.white,
          textStyle: OrmaText.label.copyWith(fontSize: 16),
          shape: const RoundedRectangleBorder(),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: OrmaColors.white,
        contentTextStyle: TextStyle(
          fontFamily: OrmaText.family,
          fontWeight: FontWeight.w600,
          fontSize: 16,
          color: OrmaColors.black,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: OrmaColors.white,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SnappyPageTransitionsBuilder(),
          TargetPlatform.iOS: SnappyPageTransitionsBuilder(),
        },
      ),
    );
  }
}
