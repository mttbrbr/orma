import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/heart_rate/heart_rate_monitor.dart';
import '../../services/heart_rate/heart_rate_source.dart';

/// Impostazioni della fascia cardio: associazione e FC massima.
class HeartRateSection extends ConsumerStatefulWidget {
  const HeartRateSection({super.key});

  @override
  ConsumerState<HeartRateSection> createState() => _HeartRateSectionState();
}

class _HeartRateSectionState extends ConsumerState<HeartRateSection> {
  late final _maxHr = TextEditingController(text: '${ref.read(settingsProvider).maxHr}');

  @override
  void dispose() {
    _maxHr.dispose();
    super.dispose();
  }

  Future<void> _pair() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final source = ref.read(heartRateSourceProvider);
    if (!await source.ensurePermissions()) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.hrPermissionDenied)));
      return;
    }
    if (!mounted) return;
    final device = await showModalBottomSheet<HrDevice>(
      context: context,
      backgroundColor: OrmaColors.black,
      shape: const Border(top: BorderSide(color: OrmaColors.white, width: 1.5)),
      builder: (_) => _ScanSheet(source: source),
    );
    if (device == null) return;
    await ref.read(settingsProvider.notifier).update(
          (s) => s.copyWith(hrDeviceId: device.id, hrDeviceName: device.name),
        );
  }

  void _saveMaxHr() {
    final v = int.tryParse(_maxHr.text.trim());
    FocusScope.of(context).unfocus();
    if (v == null || v < 120 || v > 230) {
      _maxHr.text = '${ref.read(settingsProvider).maxHr}';
      return;
    }
    unawaited(ref.read(settingsProvider.notifier).update((s) => s.copyWith(maxHr: v)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final viewer = ref.watch(viewerModeProvider);
    final hint = OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.grey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (viewer)
          const SizedBox.shrink()
        else if (!s.hasHrDevice) ...[
          Text(l.hrHint, style: hint),
          const SizedBox(height: 8),
          TextButton(onPressed: _pair, child: Text(l.hrPair)),
        ] else
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.hrDeviceName.toUpperCase(),
                      style: OrmaText.label.copyWith(fontSize: 18, color: OrmaColors.white),
                    ),
                    const SizedBox(height: 4),
                    Consumer(
                      builder: (context, ref, _) {
                        final hr = ref.watch(heartRateProvider);
                        return Text(
                          hr.connected
                              ? '${l.hrConnected}${hr.bpm == null ? '' : ' · ${hr.bpm} ${l.bpmUnit}'}'
                              : l.hrDisconnected,
                          style: hint.copyWith(color: hr.connected ? OrmaColors.white : OrmaColors.grey),
                        );
                      },
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => ref
                    .read(settingsProvider.notifier)
                    .update((s) => s.copyWith(hrDeviceId: '', hrDeviceName: '')),
                child: Text(l.hrForget),
              ),
            ],
          ),
        if (!viewer) const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _maxHr,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                style: OrmaText.body.copyWith(color: OrmaColors.white),
                cursorColor: OrmaColors.white,
                onSubmitted: (_) => _saveMaxHr(),
                decoration: InputDecoration(
                  labelText: l.maxHrLabel,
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
            TextButton(onPressed: _saveMaxHr, child: Text(l.save)),
          ],
        ),
        const SizedBox(height: 8),
        Text(l.maxHrHint, style: hint),
      ],
    );
  }
}

/// Ricerca delle fasce: tocca una fascia per associarla.
class _ScanSheet extends StatefulWidget {
  const _ScanSheet({required this.source});
  final HeartRateSource source;

  @override
  State<_ScanSheet> createState() => _ScanSheetState();
}

class _ScanSheetState extends State<_ScanSheet> {
  StreamSubscription<List<HrDevice>>? _sub;
  List<HrDevice> _devices = const [];
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    unawaited(_sub?.cancel());
    setState(() {
      _scanning = true;
      _devices = const [];
    });
    _sub = widget.source.scan().listen(
          (d) => setState(() => _devices = d),
          onError: (Object _) => setState(() => _scanning = false),
          onDone: () => setState(() => _scanning = false),
        );
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    unawaited(widget.source.stopScan());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.hrSection, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
            const SizedBox(height: 12),
            for (final d in _devices)
              InkWell(
                onTap: () => Navigator.pop(context, d),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.favorite_border_rounded, color: OrmaColors.white),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          d.name.toUpperCase(),
                          style: OrmaText.label.copyWith(fontSize: 18, color: OrmaColors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_devices.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  _scanning ? l.hrSearching : l.hrNoneFound,
                  style: OrmaText.body.copyWith(color: OrmaColors.grey),
                ),
              ),
            if (_scanning)
              const LinearProgressIndicator(minHeight: 2, color: OrmaColors.white, backgroundColor: OrmaColors.greyDark)
            else
              TextButton(onPressed: _start, child: Text(l.hrRetry)),
          ],
        ),
      ),
    );
  }
}
