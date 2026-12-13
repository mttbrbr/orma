import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';

/// Valore in funzione della distanza (km): quota, battito…
class ProfileChart extends StatelessWidget {
  const ProfileChart({
    required this.profile,
    required this.unit,
    this.minSpan = 20,
    this.height = 140,
    super.key,
  });

  /// (distanza m, valore).
  final List<(double, double)> profile;

  /// Unità nel tooltip ("m", "bpm").
  final String unit;

  /// Escursione verticale minima: un profilo quasi piatto resta piatto.
  final double minSpan;
  final double height;

  static List<FlSpot> _spots(List<(double, double)> profile, {int maxPoints = 240}) {
    final step = math.max(1, (profile.length / maxPoints).ceil());
    return [
      for (var i = 0; i < profile.length; i += step) FlSpot(profile[i].$1 / 1000, profile[i].$2),
      if ((profile.length - 1) % step != 0) FlSpot(profile.last.$1 / 1000, profile.last.$2),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final spots = _spots(profile);
    if (spots.length < 2) return SizedBox(height: height);
    final minA = spots.map((s) => s.y).reduce(math.min);
    final maxA = spots.map((s) => s.y).reduce(math.max);
    final span = math.max(minSpan, maxA - minA);
    final bottom = ((minA - span * 0.1) / 5).floorToDouble() * 5;
    final top = ((minA + span * 1.1) / 5).ceilToDouble() * 5;
    final maxX = spots.last.x;
    const axis = TextStyle(
      fontFamily: OrmaText.family,
      fontWeight: FontWeight.w600,
      fontSize: 11,
      color: OrmaColors.grey,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    final yInterval = math.max(5.0, ((top - bottom) / 3 / 5).roundToDouble() * 5);

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX,
          minY: bottom,
          maxY: top,
          clipData: const FlClipData.all(),
          backgroundColor: OrmaColors.black,
          borderData: FlBorderData(
            show: true,
            border: const Border(bottom: BorderSide(color: OrmaColors.greyDark)),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: yInterval,
            getDrawingHorizontalLine: (_) => const FlLine(color: OrmaColors.greyDark, strokeWidth: 0.6),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                interval: yInterval,
                getTitlesWidget: (v, meta) => v == meta.max || v == meta.min
                    ? const SizedBox.shrink()
                    : Text(v.toStringAsFixed(0), style: axis),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: maxX <= 6 ? 1 : (maxX / 6).ceilToDouble(),
                getTitlesWidget: (v, meta) => v == meta.max && v % 1 != 0
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(v.toStringAsFixed(0), style: axis),
                      ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => OrmaColors.white,
              tooltipBorderRadius: BorderRadius.zero,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${s.y.toStringAsFixed(0)} $unit',
                    axis.copyWith(color: OrmaColors.black, fontSize: 13),
                  ),
              ],
            ),
            getTouchedSpotIndicator: (bar, idx) => [
              for (final _ in idx)
                const TouchedSpotIndicatorData(
                  FlLine(color: OrmaColors.grey, strokeWidth: 1),
                  FlDotData(show: false),
                ),
            ],
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              color: OrmaColors.white,
              barWidth: 2,
              isStrokeJoinRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: OrmaColors.greyDark),
            ),
          ],
        ),
      ),
    );
  }
}
