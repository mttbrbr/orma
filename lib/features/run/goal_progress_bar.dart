import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_scheme_scope.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/recording/run_recorder.dart';
import 'plan_sheet.dart';

/// Barra sottile dell'avanzamento verso l'obiettivo (solo se c'è).
class GoalProgressBar extends ConsumerWidget {
  const GoalProgressBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(runRecorderProvider);
    final progress = s.goalProgress;
    if (progress == null) return const SizedBox.shrink();
    final scheme = OrmaSchemeScope.of(context);
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 4,
              color: scheme.secondary.withValues(alpha: 0.35),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(color: scheme.foreground),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            progress >= 1 ? l.goalReachedShort : planSummary(l, s.plan.copyWith(targetPace: false), locale),
            style: OrmaText.label.copyWith(color: scheme.secondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
