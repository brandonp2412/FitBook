import 'dart:math';

import 'package:drafter/drafter.dart';
import 'package:drafter/painting.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

const _axisLabelFontSize = 12.0;
const _axisLabelFontWeight = FontWeight.w600;
const _xAxisLabelMinGap = 12.0;
const _chartTopInset = 24.0;
const _chartBottomLabelInset = 38.0;
const _tooltipPadding = 8.0;
const _tooltipRowHeight = 16.0;
const _tooltipDotGap = 8.0;
const _tooltipFontSize = 10.0;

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

  @visibleForTesting
  static Path sampleCurvePath(List<Offset> points, double smoothnessValue) {
    final smoothness = smoothnessValue.clamp(0.0, 1.0);
    if (points.length < 3 || smoothness == 0) {
      return polylinePath(points);
    }
    if ((smoothness - 0.35).abs() < 0.001) return smoothPath(points);

    // Catmull-Rom style curve, matching Flex. Control points are left
    // unclamped so the tangent through each point stays continuous; clamping
    // them per segment produced visible kinks wherever a steep change sat
    // next to a gentle one. The plot area is clipped when drawing.
    final controlScale = smoothness / 2.1;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i == 0 ? i : i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[i + 2 >= points.length ? i + 1 : i + 2];
      final c1 = Offset(
        p1.dx + (p2.dx - p0.dx) * controlScale,
        p1.dy + (p2.dy - p0.dy) * controlScale,
      );
      final c2 = Offset(
        p2.dx - (p3.dx - p1.dx) * controlScale,
        p2.dy - (p3.dy - p1.dy) * controlScale,
      );
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  @visibleForTesting
  static (double, double) calculateBounds({
    required List<AppLineChartPoint> points,
    required bool startAtZero,
    double? referenceValue,
  }) {
    if (points.isEmpty) return (0, 1);

    var minY = points.first.value;
    var maxY = points.first.value;
    for (final point in points.skip(1)) {
      if (point.value < minY) minY = point.value;
      if (point.value > maxY) maxY = point.value;
    }

    final reference = referenceValue;
    if (reference != null) {
      if (reference < minY) minY = reference;
      if (reference > maxY) maxY = reference;
    }
    if (startAtZero) minY = 0;

    if (minY == maxY) {
      if (minY == 0) {
        maxY = 1;
      } else {
        final padding = minY.abs() * 0.05;
        final resolvedPadding = padding == 0 ? 0.5 : padding;
        minY -= resolvedPadding;
        maxY += resolvedPadding;
      }
    }
    return (minY, maxY);
  }

  static double _niceYStep(double span) {
    final target = span / 4;
    final magnitude = pow(10, (log(target) / ln10).floor()).toDouble();
    final scaled = target / magnitude;
    final nice = switch (true) {
      _ when scaled < 1.5 => 1.0,
      _ => switch (true) {
          _ when scaled < 2.25 => 2.0,
          _ => scaled < 7.5 ? 5.0 : 10.0
        }
    };
    final step = nice * magnitude;
    return span >= 1 && step < 1 ? 1 : step;
  }

  @visibleForTesting
  static (double, double, double) calculateAxis((double, double) bounds) {
    final minValue = bounds.$1;
    final maxValue = bounds.$2;
    final span = maxValue - minValue;
    final step = _niceYStep(span);
    final lower = (minValue / step).floor() * step;
    final upper = (maxValue / step).ceil() * step;
    return (lower, upper > lower ? upper : lower + step, step);
  }

  @visibleForTesting
  static double tooltipTopForMarks(
    List<double> markYs, {
    required int rowCount,
  }) {
    if (markYs.isEmpty) return 0;

    final tooltipHeight = rowCount * _tooltipRowHeight + _tooltipPadding * 2;
    return markYs.reduce(min) - tooltipHeight - _tooltipDotGap;
  }

  @visibleForTesting
  static List<int> selectXAxisLabelIndices(
    List<double> centers,
    List<double> widths,
    double minGap,
  ) {
    final count = centers.length;
    if (count == 0) return const [];
    if (count == 1) return const [0];

    final order = List<int>.generate(count, (index) => index)
      ..sort((a, b) => centers[a].compareTo(centers[b]));
    final first = order.first;
    final last = order.last;
    final lastLeft = centers[last] - widths[last] / 2;

    final packed = <int>[first];
    var lastRight = centers[first] + widths[first] / 2;
    for (final index in order.skip(1).take(count - 2)) {
      final left = centers[index] - widths[index] / 2;
      final right = centers[index] + widths[index] / 2;
      if (left < lastRight + minGap || right + minGap > lastLeft) continue;
      packed.add(index);
      lastRight = right;
    }
    packed.add(last);

    if (packed.length <= 2 || packed.length == count) {
      packed.sort();
      return packed;
    }

    double gapBetween(int previous, int current) =>
        centers[current] -
        widths[current] / 2 -
        (centers[previous] + widths[previous] / 2);

    for (var slots = packed.length; slots >= 2; slots--) {
      final latestPositions = List<int>.filled(slots, -1);
      latestPositions[slots - 1] = count - 1;
      var feasible = true;
      for (var slot = slots - 2; slot >= 1; slot--) {
        final nextIndex = order[latestPositions[slot + 1]];
        for (var position = latestPositions[slot + 1] - 1;
            position >= slot;
            position--) {
          if (gapBetween(order[position], nextIndex) >= minGap) {
            latestPositions[slot] = position;
            break;
          }
        }
        if (latestPositions[slot] < 0) {
          feasible = false;
          break;
        }
      }
      if (!feasible) continue;

      final spaced = <int>[first];
      var previousPosition = 0;
      for (var slot = 1; slot < slots - 1; slot++) {
        final target = centers[first] +
            (centers[last] - centers[first]) * slot / (slots - 1);
        final nextIndex = order[latestPositions[slot + 1]];
        var bestPosition = -1;
        var bestDistance = double.infinity;
        for (var position = previousPosition + 1;
            position <= latestPositions[slot];
            position++) {
          final index = order[position];
          if (gapBetween(spaced.last, index) < minGap ||
              gapBetween(index, nextIndex) < minGap) {
            continue;
          }
          final distance = (centers[index] - target).abs();
          if (distance <= bestDistance) {
            bestDistance = distance;
            bestPosition = position;
          }
        }
        if (bestPosition < 0) {
          feasible = false;
          break;
        }
        spaced.add(order[bestPosition]);
        previousPosition = bestPosition;
      }
      if (!feasible) continue;
      spaced.add(last);
      if (List.generate(spaced.length - 1, (i) => i).any(
        (i) => gapBetween(spaced[i], spaced[i + 1]) < minGap,
      )) {
        continue;
      }
      spaced.sort();
      return spaced;
    }
    packed.sort();
    return packed;
  }

  Set<int> _bottomLabelIndexes(CartesianScale scale, Color labelColor) {
    if (bottomLabels.isEmpty || scale.count <= 0) return const {};

    final count =
        bottomLabels.length < scale.count ? bottomLabels.length : scale.count;
    final centers = [
      for (var index = 0; index < count; index++) scale.xForIndex(index),
    ];
    final widths = [
      for (var index = 0; index < count; index++)
        measureChartText(
          bottomLabels[index],
          fontSize: _axisLabelFontSize,
          weight: _axisLabelFontWeight,
          color: labelColor,
        ),
    ];
    var selected = selectXAxisLabelIndices(centers, widths, _xAxisLabelMinGap);

    final cap = maxBottomTitles;
    if (cap != null && selected.length > cap && cap > 0) {
      if (cap == 1) return {selected.first};
      selected = [
        for (var slot = 0; slot < cap; slot++)
          selected[((selected.length - 1) * slot / (cap - 1)).round()],
      ];
    }
    return selected.toSet();
  }

  @override
  Widget build(BuildContext context) {
    final axisLabelColor = Theme.of(context).colorScheme.onSurface;
    final visiblePoints = [for (final line in series) ...line.points];
    final boundsPoints = visiblePoints.isEmpty ? fallbackPoints : visiblePoints;
    final valueBounds = calculateBounds(
      points: boundsPoints,
      startAtZero: startAtZero,
      referenceValue: referenceValue,
    );
    final axis = calculateAxis(valueBounds);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final renderer = _AppLineChartRenderer(
          series: series,
          curveSmoothness: curveSmoothness,
          showGridlines: showGridlines,
          rowCount: bottomLabels.length,
          minY: axis.$1,
          maxY: axis.$2,
          yStep: axis.$3,
          referenceValue: referenceValue,
          referenceColor: referenceColor,
          axisLabelFormatter: axisLabelFormatter,
          axisLabelColor: axisLabelColor,
          accessibilityLabel: accessibilityLabel,
          accessibilityValue: accessibilityValue,
        );
        final scale = renderer.scaleFor(size);
        final labelIndexes = _bottomLabelIndexes(scale, axisLabelColor);

        return Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            _AppLineChartInteraction(
              renderer: renderer,
              tooltipText: tooltipText,
            ),
            IgnorePointer(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final index in labelIndexes)
                    if (index >= 0 &&
                        index < bottomLabels.length &&
                        scale.count > index)
                      Positioned(
                        key: ValueKey('app-line-x-label-$index'),
                        left: scale.xForIndex(index) - 44,
                        top: scale.bounds.bottom + 8,
                        width: 88,
                        child: Text(
                          bottomLabels[index],
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: axisLabelColor,
                            fontWeight: _axisLabelFontWeight,
                            fontSize: _axisLabelFontSize,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AppLineChartInteraction extends StatefulWidget {
  final _AppLineChartRenderer renderer;
  final String Function(int index, double value) tooltipText;

  const _AppLineChartInteraction({
    required this.renderer,
    required this.tooltipText,
  });

  @override
  State<_AppLineChartInteraction> createState() =>
      _AppLineChartInteractionState();
}

class _AppLineChartInteractionState extends State<_AppLineChartInteraction> {
  final ValueNotifier<int?> _activeIndex = ValueNotifier(null);

  void _activate(Offset position, ChartScene scene) {
    final bounds = scene.bounds;
    if (bounds == null || !bounds.rect.contains(position)) {
      _activeIndex.value = null;
      return;
    }
    _activeIndex.value = ChartHitTest.nearestIndexAtX(scene, position.dx);
  }

  void _clear() {
    _activeIndex.value = null;
  }

  bool get _keepTooltipOnTapUp {
    if (kIsWeb) return true;
    return switch (defaultTargetPlatform) {
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows =>
        true,
      _ => false,
    };
  }

  @override
  void didUpdateWidget(_AppLineChartInteraction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.renderer, widget.renderer)) _clear();
  }

  @override
  void dispose() {
    _activeIndex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = DrafterTheme.of(context);
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final scene = widget.renderer.buildScene(constraints.biggest);
        return MouseRegion(
          onHover: (event) => _activate(event.localPosition, scene),
          onExit: (_) => _clear(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) => _activate(details.localPosition, scene),
            onPanStart: (details) => _activate(details.localPosition, scene),
            onPanUpdate: (details) => _activate(details.localPosition, scene),
            onPanEnd: (_) => _clear(),
            onPanCancel: _clear,
            onTapDown: (details) => _activate(details.localPosition, scene),
            onTapUp: (details) {
              _activate(details.localPosition, scene);
              if (!_keepTooltipOnTapUp) _clear();
            },
            onTapCancel: _clear,
            onLongPressStart: (details) =>
                _activate(details.localPosition, scene),
            onLongPressMoveUpdate: (details) =>
                _activate(details.localPosition, scene),
            onLongPressEnd: (_) => _clear(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ChartCanvas(renderer: widget.renderer, animate: false),
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _AppLineTooltipPainter(
                          activeIndex: _activeIndex,
                          scene: scene,
                          theme: theme,
                          colors: colors,
                          tooltipText: widget.tooltipText,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AppLineTooltipPainter extends CustomPainter {
  final ValueNotifier<int?> activeIndex;
  final ChartScene scene;
  final DrafterThemeColors theme;
  final ColorScheme colors;
  final String Function(int index, double value) tooltipText;

  _AppLineTooltipPainter({
    required this.activeIndex,
    required this.scene,
    required this.theme,
    required this.colors,
    required this.tooltipText,
  }) : super(repaint: activeIndex);

  @override
  void paint(Canvas canvas, Size size) {
    final index = activeIndex.value;
    final bounds = scene.bounds;
    if (index == null || bounds == null) return;

    final marks = ChartHitTest.marksAtIndex(scene, index);
    if (marks.isEmpty) return;

    var highest = marks.first;
    for (final mark in marks.skip(1)) {
      if (mark.value > highest.value) highest = mark;
    }

    final x = scene.scale?.xForIndex(index) ?? highest.center.dx;
    drawTrackball(
      canvas,
      x: x,
      top: bounds.top,
      bottom: bounds.bottom,
      lineColor: theme.crosshair,
    );
    final centerPaint = Paint()..color = colors.surface;
    final ringPaint = Paint();
    for (final mark in marks) {
      canvas
        ..drawCircle(mark.center, 5.5, ringPaint..color = mark.color)
        ..drawCircle(mark.center, 3.5, centerPaint);
    }
    final text = tooltipText(highest.index, highest.value);
    final textWidth = measureChartText(
      text,
      color: colors.onSurface,
      fontSize: _tooltipFontSize,
    );
    final tooltipWidth = textWidth + _tooltipPadding * 2;
    final tooltipHeight = _tooltipRowHeight + _tooltipPadding * 2;
    var left = x + 12;
    if (left + tooltipWidth > size.width) left = x - 12 - tooltipWidth;
    left = left.clamp(0.0, max(0.0, size.width - tooltipWidth)).toDouble();
    final top = AppLineChart.tooltipTopForMarks(
      [for (final mark in marks) mark.center.dy],
      rowCount: 1,
    ).clamp(0.0, max(0.0, size.height - tooltipHeight)).toDouble();

    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, tooltipWidth, tooltipHeight),
      const Radius.circular(8),
    );
    canvas.drawRRect(box, Paint()..color = colors.surfaceContainerHighest);
    canvas.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = colors.outlineVariant,
    );
    drawChartText(
      canvas,
      text,
      Offset(left + _tooltipPadding, top + tooltipHeight / 2),
      color: colors.onSurface,
      fontSize: _tooltipFontSize,
      v: VAlign.center,
    );
  }

  @override
  bool shouldRepaint(covariant _AppLineTooltipPainter oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.theme != theme ||
      oldDelegate.colors != colors ||
      oldDelegate.tooltipText != tooltipText;
}

class _AppLineChartRenderer extends ChartRenderer
    implements InteractiveRenderer {
  final List<AppLineChartSeries> series;
  final double curveSmoothness;
  final bool showGridlines;
  final int rowCount;
  final double minY;
  final double maxY;
  final double yStep;
  final double? referenceValue;
  final Color referenceColor;
  final String Function(double value) axisLabelFormatter;
  final Color axisLabelColor;
  final String _accessibilityLabel;
  final String _accessibilityValue;

  const _AppLineChartRenderer({
    required this.series,
    required this.curveSmoothness,
    required this.showGridlines,
    required this.rowCount,
    required this.minY,
    required this.maxY,
    required this.yStep,
    required this.referenceValue,
    required this.referenceColor,
    required this.axisLabelFormatter,
    required this.axisLabelColor,
    required String accessibilityLabel,
    required String accessibilityValue,
  })  : _accessibilityLabel = accessibilityLabel,
        _accessibilityValue = accessibilityValue;

  ChartBounds boundsFor(Size size) => ChartBounds.insets(
        size,
        left: 48,
        top: _chartTopInset,
        right: 8,
        bottom: _chartBottomLabelInset,
      );

  CartesianScale scaleFor(Size size) => CartesianScale(
        bounds: boundsFor(size),
        count: rowCount,
        minValue: minY,
        maxValue: maxY,
      );

  Path _linePath(List<Offset> points, {required bool curved}) => curved
      ? AppLineChart.sampleCurvePath(points, curveSmoothness)
      : polylinePath(points);

  List<Offset> _pixelPoints(AppLineChartSeries line, CartesianScale scale) => [
        for (final point in line.points)
          Offset(scale.xForIndex(point.index), scale.yForValue(point.value)),
      ];

  void _drawAxes(
    Canvas canvas,
    CartesianScale scale,
    DrafterThemeColors theme,
  ) {
    final tickCount = ((maxY - minY) / yStep).round();
    final gridPaint = Paint()
      ..color = axisLabelColor.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var i = 0; i <= tickCount; i++) {
      final value = minY + yStep * i;
      if (showGridlines) {
        final y = scale.yForValue(value);
        canvas.drawLine(
          Offset(scale.bounds.left, y),
          Offset(scale.bounds.right, y),
          gridPaint,
        );
      }
      drawChartText(
        canvas,
        axisLabelFormatter(value),
        Offset(scale.bounds.left - 7, scale.yForValue(value)),
        color: axisLabelColor,
        fontSize: _axisLabelFontSize,
        weight: _axisLabelFontWeight,
        h: HAlign.end,
        v: VAlign.center,
      );
    }
  }

  void _drawReference(Canvas canvas, CartesianScale scale) {
    final value = referenceValue;
    if (value == null) return;
    final y = scale.yForValue(value);
    canvas.drawLine(
      Offset(scale.bounds.left, y),
      Offset(scale.bounds.right, y),
      Paint()
        ..color = referenceColor.withValues(alpha: 0.55)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawSeries(
    Canvas canvas,
    AppLineChartSeries line,
    CartesianScale scale,
    DrafterThemeColors theme,
    double progress,
  ) {
    final points = _pixelPoints(line, scale);
    if (points.isEmpty) return;
    if (points.length == 1) {
      canvas.drawCircle(
        points.single,
        max(3.0, line.strokeWidth),
        Paint()..color = line.color,
      );
      return;
    }

    final path = line.dashed
        ? polylinePath(points)
        : _linePath(points, curved: line.curved);
    final paint = Paint()
      ..color = line.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = line.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    if (line.dashed) {
      for (final metric in trimPath(path, progress).computeMetrics()) {
        var distance = 0.0;
        while (distance < metric.length) {
          final end = min(distance + 5, metric.length);
          canvas.drawPath(metric.extractPath(distance, end), paint);
          distance += 10;
        }
      }
      return;
    }
    if (line.fill) {
      final fillPath = Path.from(path)
        ..lineTo(points.last.dx, scale.bounds.bottom)
        ..lineTo(points.first.dx, scale.bounds.bottom)
        ..close();
      canvas.drawPath(
        fillPath,
        Paint()
          ..style = PaintingStyle.fill
          ..shader = areaGradientShader(
            line.color,
            top: points.map((point) => point.dy).reduce(min),
            bottom: scale.bounds.bottom,
            topAlpha: series.length > 1 ? 0.16 : 0.3,
          ),
      );
    }

    canvas.drawPath(trimPath(path, progress), paint);
  }

  @override
  void draw(
    Canvas canvas,
    Size size,
    DrafterThemeColors theme,
    double progress,
  ) {
    if (size.isEmpty) return;
    final scale = scaleFor(size);
    _drawAxes(canvas, scale, theme);
    canvas.save();
    // Keep curve overshoot and round caps inside the plot, like Flex. Pad by
    // half the widest stroke so lines on the edges aren't shaved.
    final pad = series.fold<double>(2, (w, line) => max(w, line.strokeWidth));
    canvas.clipRect(scale.bounds.rect.inflate(pad / 2));
    _drawReference(canvas, scale);
    for (final line in series) {
      _drawSeries(canvas, line, scale, theme, progress);
    }
    canvas.restore();
  }

  @override
  ChartScene buildScene(Size size) {
    final scale = scaleFor(size);
    final marks = <PlotMark>[];
    for (var seriesIndex = 0; seriesIndex < series.length; seriesIndex++) {
      final line = series[seriesIndex];
      for (final point in line.points) {
        if (point.index < 0 || point.index >= rowCount) continue;
        marks.add(
          PlotMark(
            index: point.index,
            seriesIndex: seriesIndex,
            seriesName: '',
            label: '',
            value: point.value,
            center: Offset(
              scale.xForIndex(point.index),
              scale.yForValue(point.value),
            ),
            color: line.color,
          ),
        );
      }
    }
    return ChartScene(
      bounds: scale.bounds,
      scale: scale,
      categories: const [],
      marks: marks,
    );
  }

  @override
  String get accessibilityLabel => _accessibilityLabel;

  @override
  String get accessibilityValue => _accessibilityValue;
}
