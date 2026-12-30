import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/orma_theme.dart';
import 'data/providers.dart';
import 'data/settings/settings.dart';
import 'features/run/lock_view.dart';
import 'features/run/run_notification.dart';
import 'features/run/run_screen.dart';
import 'l10n/gen/app_localizations.dart';
import 'services/home/home_bridge.dart';
import 'services/sync/nocodb_controller.dart';

class OrmaApp extends ConsumerWidget {
  const OrmaApp({this.home = const RunScreen(), super.key});

  final Widget home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(settingsProvider.select((s) => s.language));
    if (!ref.watch(viewerModeProvider)) ref.watch(homeWidgetSyncProvider);
    if (!ref.watch(viewerModeProvider)) ref.watch(runNotificationProvider);
    ref.watch(nocoDbProvider.select((s) => s.config.configured));
    return MaterialApp(
      locale: switch (language) {
        AppLanguage.system => null,
        AppLanguage.it => const Locale('it'),
        AppLanguage.en => const Locale('en'),
      },
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: OrmaTheme.dark(),
      darkTheme: OrmaTheme.dark(),
      themeMode: ThemeMode.dark,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: ref.watch(viewerModeProvider)
          ? null
          : (context, child) => LockGuard(child: child ?? const SizedBox.shrink()),
      home: home,
    );
  }
}
