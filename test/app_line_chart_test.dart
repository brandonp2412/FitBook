import 'package:drafter/painting.dart';
import 'package:fit_book/app_line_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('dense history keeps chart axis widgets bounded', (
    WidgetTester tester,
  ) async {
    const count = 1500;
    final points = List.generate(
      count,
      (index) => AppLineChartPoint(index, 70 + (index % 20).toDouble()),
    );
    final labels = List.generate(count, (index) => 'Day $index');
    var axisTextCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 240,
              child: AppLineChart(
                series: [
                  AppLineChartSeries(
                    points: points,
                    color: Colors.blue,
                    strokeWidth: 2,
                  ),
                ],
                fallbackPoints: points,
                bottomLabels: labels,
                referenceColor: Colors.black,
                startAtZero: false,
                axisLabelFormatter: (value) {
                  axisTextCount++;
                  return value.toStringAsFixed(0);
                },
                tooltipText: (index, value) => '$value at $index',
                accessibilityLabel: 'Dense chart',
                accessibilityValue: '1500 samples',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(ChartCanvas), findsOneWidget);
    final horizontalLabels = tester
        .widgetList<Text>(find.byType(Text))
        .where((widget) => widget.data?.startsWith('Day ') ?? false)
        .length;
    expect(horizontalLabels, lessThan(12));
    expect(axisTextCount, lessThanOrEqualTo(15));
    expect(tester.takeException(), isNull);
  });

  test('chart bounds preserve zero baseline and visible reference line', () {
    final bounds = AppLineChart.calculateBounds(
      points: const [AppLineChartPoint(0, 70), AppLineChartPoint(1, 80)],
      startAtZero: true,
      referenceValue: 90,
    );

    expect(bounds.$1, 0);
    expect(bounds.$2, 90);
  });

  test(
    'chart bounds include a goal below visible data when not zero-based',
    () {
      final bounds = AppLineChart.calculateBounds(
        points: const [AppLineChartPoint(0, 70), AppLineChartPoint(1, 80)],
        startAtZero: false,
        referenceValue: 65,
      );

      expect(bounds.$1, 65);
      expect(bounds.$2, 80);
    },
  );

  test('y-axis uses readable integer ticks for tightly clustered weights', () {
    final axis = AppLineChart.calculateAxis((76.32, 77.43));
    expect(axis.$1, 76);
    expect(axis.$2, 78);
    expect(axis.$3, 1);

    final wide = AppLineChart.calculateAxis((74.4, 85.6));
    expect(wide.$1, 70);
    expect(wide.$2, 90);
    expect(wide.$3, 5);
  });

  test('x-axis labels keep both ends and balance intermediate labels', () {
    final selected = AppLineChart.selectXAxisLabelIndices(
      const [0, 20, 40, 60, 80, 100],
      const [18, 18, 18, 18, 18, 18],
      12,
    );

    expect(selected.first, 0);
    expect(selected.last, 5);
    expect(selected, orderedEquals([0, 3, 5]));
  });

  testWidgets('line chart renders through Drafter with responsive labels', (
    WidgetTester tester,
  ) async {
    final labels = List.generate(20, (index) => 'D$index');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1000,
            height: 300,
            child: AppLineChart(
              series: const [
                AppLineChartSeries(
                  points: [
                    AppLineChartPoint(0, 70),
                    AppLineChartPoint(1, 72),
                    AppLineChartPoint(2, 71),
                  ],
                  color: Colors.blue,
                  strokeWidth: 3,
                  curved: true,
                  fill: true,
                ),
              ],
              fallbackPoints: const [
                AppLineChartPoint(0, 70),
                AppLineChartPoint(1, 72),
                AppLineChartPoint(2, 71),
              ],
              bottomLabels: labels,
              referenceValue: 75,
              referenceColor: Colors.black,
              startAtZero: false,
              axisLabelFormatter: (value) => value.toStringAsFixed(0),
              tooltipText: (index, value) => '$value at $index',
              accessibilityLabel: 'Value chart',
              accessibilityValue: 'Latest 71 kg',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(ChartCanvas), findsOneWidget);
    expect(find.byKey(const ValueKey('app-line-x-label-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('app-line-x-label-19')), findsOneWidget);

    final visibleLabels = tester
        .widgetList<Text>(find.byType(Text))
        .where((widget) => widget.data?.startsWith('D') ?? false)
        .length;
    expect(visibleLabels, inInclusiveRange(13, 19));

    final semantics = tester.getSemantics(find.byType(ChartCanvas));
    expect(semantics.label, 'Value chart');
    expect(semantics.value, 'Latest 71 kg');

    expect(tester.takeException(), isNull);
  });
  test('curve smoothness changes the drawn path without moving data anchors',
      () {
    const points = [
      Offset(10, 80),
      Offset(90, 20),
      Offset(170, 60),
      Offset(250, 10),
      Offset(330, 45),
    ];
    final straight = AppLineChart.sampleCurvePath(points, 0);
    final subtle = AppLineChart.sampleCurvePath(points, 0.35);
    final strong = AppLineChart.sampleCurvePath(points, 1);
    final lengths = [
      straight.computeMetrics().single.length,
      subtle.computeMetrics().single.length,
      strong.computeMetrics().single.length,
    ];
    expect(lengths[1], greaterThan(lengths[0]));
    expect(lengths[2], greaterThan(lengths[1]));
    for (final path in [straight, subtle, strong]) {
      final metric = path.computeMetrics().single;
      expect(metric.getTangentForOffset(0)!.position, points.first);
      expect(metric.getTangentForOffset(metric.length)!.position, points.last);
    }
  });

  test('curved path is smooth through every data point', () {
    const points = [
      Offset(0, 50),
      Offset(40, 48),
      Offset(80, 0),
      Offset(120, 52),
      Offset(160, 50),
    ];
    for (final smoothness in [0.35, 0.7]) {
      final metric = AppLineChart.sampleCurvePath(points, smoothness)
          .computeMetrics()
          .single;
      // Walk the path and make sure the direction never jumps sharply, which
      // is what the old per-segment clamping did at steep changes.
      Offset? previous;
      for (var i = 1; i < 400; i++) {
        final tangent = metric.getTangentForOffset(metric.length * i / 400)!;
        final direction = tangent.vector;
        if (previous != null) {
          final dot = previous.dx * direction.dx + previous.dy * direction.dy;
          expect(dot, greaterThan(0.9), reason: 'kink at step $i');
        }
        previous = direction;
      }
    }
  });
}
