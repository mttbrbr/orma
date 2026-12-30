import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/stats/period_stats.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../data/settings/settings.dart';
import '../../l10n/gen/app_localizations.dart';

/// Ponte con la schermata Home di Android: widget della settimana e
/// scorciatoia "Inizia corsa".
class HomeBridge {
  HomeBridge() {
    if (!_supported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'action' && call.arguments is String) _actions.add(call.arguments as String);
    });
  }

  static const _channel = MethodChannel('it.mttbrbr.orma/home');
  static bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final _actions = StreamController<String>.broadcast();

  /// Azioni arrivate con l'app già aperta.
  Stream<String> get actions => _actions.stream;

  /// Azione con cui l'app è stata avviata (una volta sola).
  Future<String?> takeLaunchAction() async {
    if (!_supported) return null;
    try {
      return await _channel.invokeMethod<String>('takeAction');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> updateWidget(Map<String, Object?> data) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('updateWidget', data);
    } on PlatformException {
      // Il widget non è essenziale.
    } on MissingPluginException {
      // Idem.
    }
  }

  Future<void> dispose() => _actions.close();
}

const startRunAction = 'start_run';

final homeBridgeProvider = Provider<HomeBridge>((ref) {
  final b = HomeBridge();
  ref.onDispose(b.dispose);
  return b;
});

/// Testi del widget per le corse date (lingua già scelta).
Map<String, Object?> weekWidgetData(List<Run> runs, AppLocalizations l, String locale, DateTime now) {
  final week = PeriodStats.thisWeek(runs.where((r) => !r.inProgress), now);
  final start = PeriodStats.weekStart(now);
  final end = DateTime(start.year, start.month, start.day + 7);
  return {
    'label': l.thisWeek,
    'value': Fmt.km(week.distanceM, locale),
    'unit': l.distanceUnit,
    'sub': week.count == 0 ? '' : '${l.runsCount(week.count)} · ${Fmt.duration(week.movingMs)}',
    'action': l.widgetStart,
    'zero': Fmt.km(0, locale),
    'zeroSub': '',
    'weekEnd': end.millisecondsSinceEpoch,
    'days': runDays(runs, now),
  };
}

/// Km per giorno di corsa nell'ultimo anno: coppie [giorno, km], con il
/// giorno come giorni dal 1/1/1970 (data locale), in ordine.
List<List<num>> runDays(List<Run> runs, DateTime now) {
  final from = DateTime(now.year - 1, now.month, now.day);
  final km = <int, double>{};
  for (final r in runs) {
    final start = r.startedAt.toLocal();
    if (r.inProgress || start.isBefore(from)) continue;
    final d = epochDay(start);
    km[d] = (km[d] ?? 0) + r.distanceM / 1000;
  }
  final days = km.keys.toList()..sort();
  return [for (final d in days) [d, double.parse(km[d]!.toStringAsFixed(2))]];
}

/// Giorni dal 1/1/1970 della data (in UTC per evitare l'ora legale).
int epochDay(DateTime local) => DateTime.utc(local.year, local.month, local.day).millisecondsSinceEpoch ~/ 86400000;

/// Lingua scelta, per i testi mostrati fuori dall'app (widget e notifica).
final appLocaleProvider = Provider<Locale>(
  (ref) => switch (ref.watch(settingsProvider.select((s) => s.language))) {
    AppLanguage.it => const Locale('it'),
    AppLanguage.en => const Locale('en'),
    AppLanguage.system => basicLocaleListResolution(
        WidgetsBinding.instance.platformDispatcher.locales,
        AppLocalizations.supportedLocales,
      ),
  },
);

/// Tiene aggiornato il widget a ogni cambio delle corse o della lingua.
final homeWidgetSyncProvider = Provider<void>((ref) {
  final bridge = ref.watch(homeBridgeProvider);
  final locale = ref.watch(appLocaleProvider);
  final l = lookupAppLocalizations(locale);
  ref.listen(runListProvider, (_, next) {
    final runs = next.value;
    if (runs == null) return;
    unawaited(bridge.updateWidget(weekWidgetData(runs, l, locale.toLanguageTag(), DateTime.now())));
  }, fireImmediately: true);
});
