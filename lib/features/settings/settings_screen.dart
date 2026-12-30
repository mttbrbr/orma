import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_locale.dart';
import '../../core/coach/run_plan.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_motion.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/split.dart';
import '../../data/providers.dart';
import '../../data/settings/settings.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/location/location_source.dart';
import '../../services/recording/run_recorder.dart';
import '../../services/voice/voice_coach.dart';
import '../shoes/shoes_screen.dart';
import '../sync/nocodb_screen.dart';
import 'backup_actions.dart';
import 'heart_rate_section.dart';

/// Impostazioni: lingua, avvisi vocali, pausa automatica, unità.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> with WidgetsBindingObserver {
  bool? _batteryOk;
  late final _keyController = TextEditingController(text: ref.read(settingsProvider).cartoKey);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshBattery();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keyController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshBattery();
  }

  Future<void> _refreshBattery() async {
    if (!Platform.isAndroid) return;
    try {
      final ok = await LocationPermissions.isIgnoringBatteryOptimizations();
      if (mounted) setState(() => _batteryOk = ok);
    } catch (_) {}
  }

  void _update(Settings Function(Settings) change) =>
      unawaited(ref.read(settingsProvider.notifier).update(change));

  void _saveKey() {
    final key = _keyController.text.trim();
    _update((s) => s.copyWith(cartoKey: key));
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).cartoKeySaved)));
  }

  void _testVoice(Settings s) {
    final locale = resolveAppLocale(s.language);
    final l = lookupAppLocalizations(locale);
    unawaited(
      ref.read(voiceCoachProvider).say(
            splitAnnouncement(
              l,
              const RunSplit(index: 1, distanceM: 1000, durationMs: 312000),
              312000,
            ),
            locale,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    // Sul PC restano solo lingua, mappa, FC massima (per le zone) e NocoDB.
    final viewer = ref.watch(viewerModeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _Label(l.language),
          _Segmented<AppLanguage>(
            value: s.language,
            options: {
              AppLanguage.system: l.languageSystem,
              AppLanguage.it: 'ITALIANO',
              AppLanguage.en: 'ENGLISH',
            },
            onChanged: (v) => _update((s) => s.copyWith(language: v)),
          ),
          if (!viewer) ...[
            const _Gap(),
            _SwitchRow(
              title: l.voiceAlerts,
              hint: l.voiceAlertsHint,
              value: s.voiceEnabled,
              onChanged: (v) => _update((s) => s.copyWith(voiceEnabled: v)),
              trailing: TextButton(
                onPressed: s.voiceEnabled ? () => _testVoice(s) : null,
                style: TextButton.styleFrom(disabledForegroundColor: OrmaColors.greyDark),
                child: Text(l.voiceTest),
              ),
            ),
            const SizedBox(height: 12),
            _Segmented<VoiceInterval>(
              value: s.voiceInterval,
              options: const {
                VoiceInterval.km05: '500 M',
                VoiceInterval.km1: '1 KM',
                VoiceInterval.km2: '2 KM',
                VoiceInterval.min5: "5'",
                VoiceInterval.min10: "10'",
              },
              onChanged: (v) => _update((s) => s.copyWith(voiceInterval: v)),
            ),
            const _Gap(),
            _SwitchRow(
              title: l.autoPause,
              hint: l.autoPauseHint,
              value: s.autoPauseEnabled,
              onChanged: (v) => _update((s) => s.copyWith(autoPauseEnabled: v)),
            ),
            const _Gap(),
            _Label(l.defaultUnit),
            _Segmented<SpeedDisplay>(
              value: s.speedDisplay,
              options: {
                SpeedDisplay.pace: '${l.unitPace}  ${l.paceUnit}',
                SpeedDisplay.speed: l.unitSpeed,
              },
              onChanged: (v) => _update((s) => s.copyWith(speedDisplay: v)),
            ),
          ],
          const _Gap(),
          _Label(l.mapSection),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _keyController,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: OrmaText.body.copyWith(color: OrmaColors.white),
                  cursorColor: OrmaColors.white,
                  onSubmitted: (_) => _saveKey(),
                  decoration: InputDecoration(
                    labelText: l.cartoKeyLabel,
                    labelStyle: OrmaText.body.copyWith(color: OrmaColors.grey),
                    floatingLabelStyle: OrmaText.label.copyWith(color: OrmaColors.grey),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: OrmaColors.greyDark),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: OrmaColors.white, width: 2),
                    ),
                  ),
                ),
              ),
              TextButton(onPressed: _saveKey, child: Text(l.save)),
            ],
          ),
          const SizedBox(height: 8),
          Text(l.cartoKeyHint, style: OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.grey)),
          if (Platform.isAndroid && _batteryOk != null) ...[
            const _Gap(),
            _Label(l.screenOff),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _batteryOk! ? l.batteryOk : l.batteryNotOk,
                    style: OrmaText.body.copyWith(
                      color: _batteryOk! ? OrmaColors.grey : OrmaColors.white,
                    ),
                  ),
                ),
                if (!_batteryOk!)
                  TextButton(
                    onPressed: () async {
                      await LocationPermissions.requestIgnoreBatteryOptimizations();
                      await _refreshBattery();
                    },
                    child: Text(l.batteryFix),
                  ),
              ],
            ),
          ],
          const _Gap(),
          _Label(l.hrSection),
          const HeartRateSection(),
          if (!viewer) ...[
            const _Gap(),
            _Label(l.shoes),
            const ShoesSettingsRow(),
          ],
          const _Gap(),
          _Label(l.nocoSection),
          const NocoDbSettingsRow(),
          if (!viewer) ...[
            const _Gap(),
            _Label(l.dataSection),
            Text(l.backupHint, style: OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.grey)),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () => BackupActions.save(context, ref),
                  child: Text(l.backupSave),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => BackupActions.restore(context, ref),
                  child: Text(l.backupRestore),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(l.importHint, style: OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.grey)),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => BackupActions.importRuns(context, ref),
                child: Text(l.importRuns),
              ),
            ),
          ],
          const _Gap(),
          _Label(l.about),
          Text(l.aboutText, style: OrmaText.body.copyWith(color: OrmaColors.grey)),
          const SizedBox(height: 8),
          Text(
            l.mapAttribution,
            style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 12, letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
      );
}

class _Gap extends StatelessWidget {
  const _Gap();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Divider(),
      );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
    this.trailing,
  });

  final String title;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: OrmaText.label.copyWith(fontSize: 18, color: OrmaColors.white)),
                const SizedBox(height: 4),
                Text(hint, style: OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.grey)),
              ],
            ),
          ),
          ?trailing,
          const SizedBox(width: 8),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// Scelta tra opzioni: l'opzione attiva è invertita (fondo bianco).
class _Segmented<T> extends StatelessWidget {
  const _Segmented({required this.value, required this.options, required this.onChanged});

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: OrmaColors.white, width: 1.5)),
      child: Row(
        children: [
          for (final e in options.entries)
            Expanded(
              child: Semantics(
                selected: e.key == value,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(e.key),
                  child: AnimatedContainer(
                    duration: OrmaMotion.fast,
                    curve: OrmaMotion.enter,
                    color: e.key == value ? OrmaColors.white : OrmaColors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    child: AnimatedDefaultTextStyle(
                      duration: OrmaMotion.fast,
                      style: OrmaText.label.copyWith(
                        fontSize: 15,
                        color: e.key == value ? OrmaColors.black : OrmaColors.white,
                      ),
                      child: Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
