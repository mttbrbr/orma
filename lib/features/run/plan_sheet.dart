import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/coach/interval_workout.dart';
import '../../core/coach/run_plan.dart';
import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_motion.dart';
import '../../core/theme/orma_text.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';

/// Riassunto del piano ("10 KM · 5'20"–5'40"").
String stepText(WorkoutStep s, String locale) => switch (s.kind) {
  StepKind.time => Fmt.duration(s.value.round()),
  StepKind.distance => s.value >= 1000 ? '${Fmt.km(s.value, locale)} km' : '${s.value.round()} m',
};

String planSummary(AppLocalizations l, RunPlan p, String locale) {
  if (p.intervalsOn) {
    final w = p.workout;
    return l.intervalsSummary(w.repeats, stepText(w.work, locale), stepText(w.recovery, locale));
  }
  final parts = [
    switch (p.goal) {
      GoalKind.none => null,
      GoalKind.distance => '${Fmt.km(p.goalDistanceM, locale)} ${l.distanceUnit.toUpperCase()}',
      GoalKind.time => Fmt.duration(p.goalTimeMs),
    },
    if (p.targetPace) '${Fmt.pace(p.paceMinSec.toDouble())}–${Fmt.pace(p.paceMaxSec.toDouble())}',
  ].nonNulls;
  return parts.join('  ·  ');
}

/// Riga sotto START: obiettivo e ritmo bersaglio della prossima corsa.
class PlanChip extends ConsumerWidget {
  const PlanChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final plan = ref.watch(settingsProvider.select((s) => s.plan));
    return TextButton(
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: OrmaColors.black,
        shape: const Border(top: BorderSide(color: OrmaColors.white, width: 1.5)),
        builder: (_) => const PlanSheet(),
      ),
      style: TextButton.styleFrom(foregroundColor: plan.isEmpty ? OrmaColors.grey : OrmaColors.white),
      child: Text(plan.isEmpty ? l.planAdd : '${l.goal}  ${planSummary(l, plan, locale)}'),
    );
  }
}

class PlanSheet extends ConsumerWidget {
  const PlanSheet({super.key});

  void _set(WidgetRef ref, RunPlan Function(RunPlan) change) =>
      unawaited(ref.read(settingsProvider.notifier).update((s) => s.copyWith(plan: change(s.plan))));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final p = ref.watch(settingsProvider.select((s) => s.plan));
    final label = OrmaText.label.copyWith(color: OrmaColors.grey);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SwitchRow(
                title: l.intervals,
                hint: l.intervalsHint,
                value: p.intervalsOn,
                onChanged: (v) => _set(ref, (p) => p.copyWith(intervalsOn: v)),
              ),
              if (p.intervalsOn) ..._intervalFields(l, ref, p.workout, locale),
              if (!p.intervalsOn) ...[
                const SizedBox(height: 24),
                Text(l.goal, style: label),
                const SizedBox(height: 10),
                _Choice<GoalKind>(
                  value: p.goal,
                  options: {GoalKind.none: l.goalNone, GoalKind.distance: l.distance, GoalKind.time: l.time},
                  onChanged: (v) => _set(ref, (p) => p.copyWith(goal: v)),
                ),
                if (p.goal == GoalKind.distance)
                  _Stepper(
                    value: '${Fmt.km(p.goalDistanceM, locale)} ${l.distanceUnit}',
                    onMinus: () => _set(ref, (p) => p.copyWith(goalDistanceM: math.max(500, p.goalDistanceM - 500))),
                    onPlus: () => _set(ref, (p) => p.copyWith(goalDistanceM: math.min(100000, p.goalDistanceM + 500))),
                    presets: {
                      '5K': () => _set(ref, (p) => p.copyWith(goalDistanceM: 5000)),
                      '10K': () => _set(ref, (p) => p.copyWith(goalDistanceM: 10000)),
                      l.halfMarathon: () => _set(ref, (p) => p.copyWith(goalDistanceM: 21097.5)),
                    },
                  ),
                if (p.goal == GoalKind.time)
                  _Stepper(
                    value: Fmt.duration(p.goalTimeMs),
                    onMinus: () =>
                        _set(ref, (p) => p.copyWith(goalTimeMs: math.max(5 * 60000, p.goalTimeMs - 5 * 60000))),
                    onPlus: () =>
                        _set(ref, (p) => p.copyWith(goalTimeMs: math.min(6 * 3600000, p.goalTimeMs + 5 * 60000))),
                    presets: {
                      '30′': () => _set(ref, (p) => p.copyWith(goalTimeMs: 30 * 60000)),
                      '45′': () => _set(ref, (p) => p.copyWith(goalTimeMs: 45 * 60000)),
                      '60′': () => _set(ref, (p) => p.copyWith(goalTimeMs: 60 * 60000)),
                    },
                  ),
                const SizedBox(height: 24),
                _SwitchRow(
                  title: l.targetPace,
                  hint: l.targetPaceHint,
                  value: p.targetPace,
                  onChanged: (v) => _set(ref, (p) => p.copyWith(targetPace: v)),
                ),
                if (p.targetPace) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _Stepper(
                          label: l.paceFrom,
                          value: Fmt.pace(p.paceMinSec.toDouble()),
                          onMinus: () => _set(ref, (p) => p.copyWith(paceMinSec: math.max(150, p.paceMinSec - 5))),
                          onPlus: () => _set(
                            ref,
                            (p) => p.copyWith(
                              paceMinSec: p.paceMinSec + 5,
                              paceMaxSec: math.max(p.paceMaxSec, p.paceMinSec + 10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _Stepper(
                          label: l.paceTo,
                          value: Fmt.pace(p.paceMaxSec.toDouble()),
                          onMinus: () => _set(
                            ref,
                            (p) => p.copyWith(
                              paceMaxSec: p.paceMaxSec - 5,
                              paceMinSec: math.min(p.paceMinSec, p.paceMaxSec - 10),
                            ),
                          ),
                          onPlus: () => _set(ref, (p) => p.copyWith(paceMaxSec: math.min(900, p.paceMaxSec + 5))),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () => Navigator.pop(context), child: Text(l.done)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _intervalFields(AppLocalizations l, WidgetRef ref, IntervalWorkout w, String locale) {
    void setW(IntervalWorkout Function(IntervalWorkout) f) => _set(ref, (p) => p.copyWith(workout: f(p.workout)));
    WorkoutStep bump(WorkoutStep s, int dir) => switch (s.kind) {
      StepKind.distance => WorkoutStep(s.kind, (s.value + dir * 100).clamp(100, 10000)),
      StepKind.time => WorkoutStep(s.kind, (s.value + dir * 15000).clamp(15000, 3600000)),
    };
    WorkoutStep switchKind(WorkoutStep s, StepKind k) =>
        s.kind == k ? s : WorkoutStep(k, k == StepKind.distance ? 400 : 90000);
    String minutes(int ms) => ms == 0 ? '—' : Fmt.duration(ms);
    final label = OrmaText.label.copyWith(color: OrmaColors.grey);
    return [
      _Stepper(
        label: l.repeatsLabel,
        value: '${w.repeats} ×',
        onMinus: () => setW((w) => w.copyWith(repeats: math.max(1, w.repeats - 1))),
        onPlus: () => setW((w) => w.copyWith(repeats: math.min(30, w.repeats + 1))),
      ),
      for (final (title, step, isWork) in [(l.workLabel, w.work, true), (l.recoveryLabel, w.recovery, false)]) ...[
        const SizedBox(height: 16),
        Text(title, style: label),
        const SizedBox(height: 8),
        _Choice<StepKind>(
          value: step.kind,
          options: {StepKind.distance: l.distance, StepKind.time: l.time},
          onChanged: (k) => setW(
            (w) => isWork ? w.copyWith(work: switchKind(w.work, k)) : w.copyWith(recovery: switchKind(w.recovery, k)),
          ),
        ),
        _Stepper(
          value: stepText(step, locale),
          onMinus: () =>
              setW((w) => isWork ? w.copyWith(work: bump(w.work, -1)) : w.copyWith(recovery: bump(w.recovery, -1))),
          onPlus: () =>
              setW((w) => isWork ? w.copyWith(work: bump(w.work, 1)) : w.copyWith(recovery: bump(w.recovery, 1))),
        ),
      ],
      Row(
        children: [
          Expanded(
            child: _Stepper(
              label: l.warmupLabel,
              value: minutes(w.warmupMs),
              onMinus: () => setW((w) => w.copyWith(warmupMs: math.max(0, w.warmupMs - 5 * 60000))),
              onPlus: () => setW((w) => w.copyWith(warmupMs: math.min(30 * 60000, w.warmupMs + 5 * 60000))),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _Stepper(
              label: l.cooldownLabel,
              value: minutes(w.cooldownMs),
              onMinus: () => setW((w) => w.copyWith(cooldownMs: math.max(0, w.cooldownMs - 5 * 60000))),
              onPlus: () => setW((w) => w.copyWith(cooldownMs: math.min(30 * 60000, w.cooldownMs + 5 * 60000))),
            ),
          ),
        ],
      ),
    ];
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.title, required this.hint, required this.value, required this.onChanged});

  final String title;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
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
      Switch(value: value, onChanged: onChanged),
    ],
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.label,
    this.presets = const {},
  });

  final String? label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final Map<String, VoidCallback> presets;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) Text(label!, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
          Row(
            children: [
              IconButton(onPressed: onMinus, icon: const Icon(Icons.remove_rounded)),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: OrmaText.number.copyWith(fontSize: 40)),
                ),
              ),
              IconButton(onPressed: onPlus, icon: const Icon(Icons.add_rounded)),
            ],
          ),
          if (presets.isNotEmpty)
            Wrap(
              spacing: 8,
              children: [for (final e in presets.entries) TextButton(onPressed: e.value, child: Text(e.key))],
            ),
        ],
      ),
    );
  }
}

/// Scelta tra opzioni: l'opzione attiva è invertita.
class _Choice<T> extends StatelessWidget {
  const _Choice({required this.value, required this.options, required this.onChanged});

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
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(e.key),
                child: AnimatedContainer(
                  duration: OrmaMotion.fast,
                  color: e.key == value ? OrmaColors.white : OrmaColors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  child: Text(
                    e.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OrmaText.label.copyWith(
                      fontSize: 15,
                      color: e.key == value ? OrmaColors.black : OrmaColors.white,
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
