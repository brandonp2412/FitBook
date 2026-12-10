import 'dart:math';

import 'package:fit_book/app_line.dart';
import 'package:flutter_test/flutter_test.dart';

double _roughness(List<double> values) {
  var total = 0.0;
  for (var i = 1; i < values.length - 1; i++) {
    total += (values[i + 1] - 2 * values[i] + values[i - 1]).abs();
  }
  return total;
}

List<double> _trailingBoxAverage(List<double> values, int window) => [
      for (var i = 0; i < values.length; i++)
        values.sublist(max(0, i - window + 1), i + 1).reduce((a, b) => a + b) /
            (i - max(0, i - window + 1) + 1),
    ];

void main() {
  test('keeps a flat series flat and a straight line straight', () {
    expect(
      smoothValues(List.filled(20, 80.0), 7),
      everyElement(closeTo(80, 1e-9)),
    );
    final line = [for (var i = 0; i < 30; i++) 70.0 + i * 0.5];
    final smoothed = smoothValues(line, 7);
    for (var i = 6; i < 24; i++) {
      expect(smoothed[i], closeTo(line[i], 1e-9));
    }
  });

  test('is much smoother than a trailing box average on noisy weights', () {
    final random = Random(42);
    final weights = [
      for (var i = 0; i < 120; i++)
        80 + 4 * sin(i / 15) + (random.nextDouble() - 0.5) * 1.2,
    ];
    final gaussian = smoothValues(weights, 7);
    final box = _trailingBoxAverage(weights, 7);
    expect(gaussian, hasLength(weights.length));
    expect(_roughness(gaussian), lessThan(_roughness(box) * 0.5));
  });

  test('passes short series through untouched', () {
    expect(smoothValues([1, 2], 7), [1, 2]);
  });
}
