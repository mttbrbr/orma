import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/coach/interval_workout.dart';
import '../../core/format/formatters.dart';
import '../../core/theme/orma_scheme_scope.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/recording/run_recorder.dart';

/// Fase delle ripetute: nome a sinistra, quanto manca a destra, barra sotto.
/// Durante il lavoro i colori si invertono, così si vede a colpo d'occhio.
class IntervalBanner extends ConsumerWidget {
  const IntervalBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(runRecorderProvider.select((s) => s.interval));
    if (st == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final scheme = OrmaSchemeScope.of(context);
    final work = st.phase.type == PhaseType.work;
    final fg = work ? scheme.background : scheme.foreground;
    final bg = work ? scheme.foreground : scheme.background;
    final title = switch (st.phase.type) {
      PhaseType.warmup => l.phaseWarmup,
      PhaseType.work => '${l.phaseWork} ${st.phase.index}/${st.repeats}',
      PhaseType.recovery => l.phaseRecovery,
      PhaseType.cooldown => l.phaseCooldown,
      PhaseType.done => l.phaseDone,
    };
    final remaining = st.phase.type == PhaseType.done
        ? ''
        : switch (st.phase.step.kind) {
            StepKind.distance => '${st.remaining.round()} m',
            StepKind.time => Fmt.duration(st.remaining.round() + 999),
          };
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(color: bg, border: Border.all(color: scheme.foreground, width: 1.5)),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Text(title, style: OrmaText.label.copyWith(color: fg, fontSize: 18))),
              Text(remaining, style: OrmaText.numberSmall.copyWith(color: fg, fontSize: 30)),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 4,
            color: fg.withValues(alpha: 0.3),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(widthFactor: st.progress, child: Container(color: fg)),
          ),
        ],
      ),
    );
  }
}
