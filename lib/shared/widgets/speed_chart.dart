import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/geo/speed_series.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../route_geometry.dart';

/// Una serie di velocità da disegnare, con lo stile della sua traccia.
class SpeedLine {
  const SpeedLine(this.samples, {this.style = RouteStyle.white});
  final List<SpeedSample> samples;
  final RouteStyle style;
}

/// Grafico della velocità (km/h) in funzione della distanza (km).
class SpeedChart extends StatelessWidget {
  const SpeedChart({required this.lines, this.height = 180, super.key});

  final List<SpeedLine> lines;
  final double height;

  /// Riduce la serie a ~[maxPoints] medie di gruppo (il grafico resta fluido).
  static List<FlSpot> _spots(List<SpeedSample> samples, {int maxPoints = 240}) {
    if (samples.isEmpty) return const [];
    final bucket = math.max(1, (samples.length / maxPoints).ceil());
    final out = <FlSpot>[];
    for (var i = 0; i < samples.length; i += bucket) {
      final group = samples.sublist(i, math.min(i + bucket, samples.length));
      final d = group.map((s) => s.distanceM).reduce((a, b) => a + b) / group.length;
      final v = group.map((s) => s.speed).reduce((a, b) => a + b) / group.length;
      out.add(FlSpot(d / 1000, v * 3.6));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final series = [for (final l in lines) (_spots(l.samples), l.style)];
    final all = series.expand((s) => s.$1).toList();
    if (all.length < 2) return SizedBox(height: height);

    final maxX = all.map((s) => s.x).reduce(math.max);
    final maxY = all.map((s) => s.y).reduce(math.max);
    final minY = all.map((s) => s.y).reduce(math.min);
    final top = (maxY / 2).ceil() * 2.0 + 1;
    final bottom = math.max(0.0, (minY / 2).floor() * 2.0 - 1);
    const axis = TextStyle(
      fontFamily: OrmaText.family,
      fontWeight: FontWeight.w600,
      fontSize: 11,
      color: OrmaColors.grey,
      fontFeatures: [FontFeature.tabularFigures()],
    );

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
            horizontalInterval: math.max(1, ((top - bottom) / 4).roundToDouble()),
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: OrmaColors.greyDark, strokeWidth: 0.6),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: math.max(1, ((top - bottom) / 4).roundToDouble()),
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
                    '${s.y.toStringAsFixed(1)} km/h',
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
            for (final (spots, style) in series)
              LineChartBarData(
                spots: spots,
                color: switch (style) {
                  RouteStyle.grey || RouteStyle.greyDashed => OrmaColors.greyMid,
                  _ => OrmaColors.white,
                },
                barWidth: 2,
                isStrokeJoinRound: true,
                dashArray: switch (style) {
                  RouteStyle.whiteDashed || RouteStyle.greyDashed => const [6, 5],
                  _ => null,
                },
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: series.length == 1,
                  color: OrmaColors.white.withValues(alpha: 0.08),
                ),
              ),
          ],
        ),
        duration: const Duration(milliseconds: 200),
      ),
    );
  }
}
