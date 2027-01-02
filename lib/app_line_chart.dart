import 'package:line_chart/line_chart.dart';
import 'package:material_ui/material_ui.dart';

@immutable
class AppLineChartPoint {
  final int index;
  final double value;

  const AppLineChartPoint(this.index, this.value);
}

@immutable
class AppLineChartSeries {
  final List<AppLineChartPoint> points;
  final Color color;
  final double strokeWidth;
  final bool curved;
  final bool fill;
  final bool dashed;

  const AppLineChartSeries({
    required this.points,
    required this.color,
    required this.strokeWidth,
    this.curved = false,
    this.fill = false,
    this.dashed = false,
  });
}

/// FitBook's chart surface: a thin wrapper over the shared [LineChart] that
/// keeps the app-side point/series models and FitBook's settings — the goal
/// reference line, the zero baseline, the bottom-title cap and the curve
/// smoothness from the chart settings page.
class AppLineChart extends StatelessWidget {
  final List<AppLineChartSeries> series;
  final double curveSmoothness;
  final bool showGridlines;
  final List<AppLineChartPoint> fallbackPoints;
  final List<String> bottomLabels;
  final int? maxBottomTitles;
  final double? referenceValue;
  final Color referenceColor;
  final bool startAtZero;
  final String Function(double value) axisLabelFormatter;
  final String Function(int index, double value) tooltipText;
  final String accessibilityLabel;
  final String accessibilityValue;

  const AppLineChart({
    super.key,
    required this.series,
    this.curveSmoothness = 0.35,
    this.showGridlines = false,
    required this.fallbackPoints,
    required this.bottomLabels,
    required this.referenceColor,
    required this.startAtZero,
    required this.axisLabelFormatter,
    required this.tooltipText,
    required this.accessibilityLabel,
    required this.accessibilityValue,
    this.maxBottomTitles,
    this.referenceValue,
  });

  @override
  Widget build(BuildContext context) {
    return LineChart(
      series: [
        for (final line in series)
          LineChartSeries(
            points: [
              for (final point in line.points)
                LineChartPoint(
                  point.index.toDouble(),
                  point.value,
                  column: point.index,
                ),
            ],
            color: line.color,
            curved: line.curved,
            fill: line.fill,
            dashed: line.dashed,
            strokeWidth: line.strokeWidth,
          ),
      ],
      xLabels: bottomLabels,
      pointCount: bottomLabels.length,
      curveSmoothness: curveSmoothness,
      showGridlines: showGridlines,
      maxXLabels: maxBottomTitles,
      startAtZero: startAtZero,
      referenceValue: referenceValue,
      referenceColor: referenceColor,
      fallbackPoints: [
        for (final point in fallbackPoints)
          LineChartPoint(
            point.index.toDouble(),
            point.value,
            column: point.index,
          ),
      ],
      yLabelFormatter: axisLabelFormatter,
      tooltipRowLabel: (mark) => tooltipText(mark.index, mark.value),
      accessibilityLabel: accessibilityLabel,
      accessibilityValue: accessibilityValue,
    );
  }
}
