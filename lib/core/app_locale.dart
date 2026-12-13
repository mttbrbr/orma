import 'package:material_ui/material_ui.dart';

import '../data/settings/settings.dart';

/// Lingua effettiva dell'app: quella scelta, oppure quella di sistema se
/// è l'italiano, altrimenti l'inglese. La stessa regola vale per la voce.
Locale resolveAppLocale(AppLanguage language, [Locale? system]) {
  switch (language) {
    case AppLanguage.it:
      return const Locale('it');
    case AppLanguage.en:
      return const Locale('en');
    case AppLanguage.system:
      final sys = system ?? WidgetsBinding.instance.platformDispatcher.locale;
      return sys.languageCode == 'it' ? const Locale('it') : const Locale('en');
  }
}
