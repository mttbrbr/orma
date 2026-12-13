import 'package:material_ui/material_ui.dart';

import '../../core/coach/interval_workout.dart';
import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';

/// Ripetute di lavoro: numero, distanza, tempo e ritmo. La più veloce è
/// invertita (fondo bianco).
class LapTable extends StatelessWidget {
  const LapTable({required this.laps, super.key});

  final List<IntervalLap> laps;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final paced = laps.where((l) => l.paceSecPerKm != null);
    final best = paced.isEmpty ? null : paced.reduce((a, b) => a.paceSecPerKm! <= b.paceSecPerKm! ? a : b);
    return Column(
      children: [
        for (final lap in laps)
          Container(
            color: lap == best ? OrmaColors.white : null,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: DefaultTextStyle(
              style: OrmaText.numberSmall.copyWith(
                fontSize: 22,
                color: lap == best ? OrmaColors.black : OrmaColors.white,
              ),
              child: Row(
                children: [
                  SizedBox(width: 36, child: Text('${lap.index}')),
                  Expanded(
                    child: Text(
                      lap.distanceM >= 1000 ? '${Fmt.km(lap.distanceM, locale)} km' : '${lap.distanceM.round()} m',
                    ),
                  ),
                  Expanded(child: Text(Fmt.duration(lap.durationMs), textAlign: TextAlign.center)),
                  Expanded(child: Text(Fmt.pace(lap.paceSecPerKm), textAlign: TextAlign.right)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
