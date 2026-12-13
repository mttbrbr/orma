import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_motion.dart';
import '../../core/theme/orma_scheme_scope.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/split.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/recording/run_recorder.dart';

/// Avviso a schermo per 4 s quando si completa un km (colori invertiti).
class SplitBanner extends ConsumerStatefulWidget {
  const SplitBanner({super.key});

  @override
  ConsumerState<SplitBanner> createState() => _SplitBannerState();
}

class _SplitBannerState extends ConsumerState<SplitBanner> {
  RunSplit? _shown;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(runRecorderProvider.select((s) => s.lastSplit), (prev, next) {
      if (next == null || next == prev) return;
      setState(() => _shown = next);
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _shown = null);
      });
    });
    final scheme = OrmaSchemeScope.of(context);
    final l = AppLocalizations.of(context);
    final split = _shown;
    return AnimatedSwitcher(
      duration: OrmaMotion.base,
      switchInCurve: OrmaMotion.enter,
      switchOutCurve: OrmaMotion.exit,
      transitionBuilder: (child, a) => SizeTransition(sizeFactor: a, child: child),
      child: split == null
          ? const SizedBox(width: double.infinity)
          : Container(
              key: ValueKey(split.index),
              width: double.infinity,
              color: scheme.foreground,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Text(
                    l.kmLabel(split.index),
                    style: OrmaText.numberSmall.copyWith(color: scheme.background),
                  ),
                  const Spacer(),
                  Text(
                    Fmt.pace(split.paceSecPerKm),
                    style: OrmaText.numberSmall.copyWith(color: scheme.background),
                  ),
                ],
              ),
            ),
    );
  }
}
