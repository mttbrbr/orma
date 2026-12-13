import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/stats/heart_rate_stats.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';

/// Tempo nelle 5 zone cardio: Z5 in alto, barra proporzionale al tempo.
class HrZoneBars extends StatelessWidget {
  const HrZoneBars({required this.zoneMs, required this.maxHr, super.key});

  final List<int> zoneMs;
  final int maxHr;

  @override
  Widget build(BuildContext context) {
    final total = zoneMs.fold<int>(0, (a, b) => a + b);
    final longest = zoneMs.reduce(math.max);
    const floors = HeartRateStats.zoneFloors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          for (var z = zoneMs.length - 1; z >= 0; z--)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 82,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: 'Z${z + 1} ', style: OrmaText.label.copyWith(color: OrmaColors.white)),
                          TextSpan(
                            text: z == 0
                                ? '<${(floors[1] * maxHr).round()}'
                                : '${(floors[z] * maxHr).round()}+',
                            style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) => Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 14,
                          width: longest == 0 ? 0 : math.max(2, c.maxWidth * zoneMs[z] / longest),
                          color: zoneMs[z] == longest ? OrmaColors.white : OrmaColors.greyMid,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 96,
                    child: Text(
                      '${Fmt.duration(zoneMs[z])}  ${total == 0 ? 0 : (100 * zoneMs[z] / total).round()}%',
                      textAlign: TextAlign.right,
                      style: OrmaText.numberSmall.copyWith(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
