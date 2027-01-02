import 'package:fit_book/settings/navigation_animation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each animation round-trips and applies to every platform', () {
    expect(NavigationAnimation.fromValue('invalid'), NavigationAnimation.fade);

    for (final animation in NavigationAnimation.values) {
      expect(NavigationAnimation.fromValue(animation.value), animation);

      final theme = navigationTransitionsTheme(animation.value);
      for (final platform in TargetPlatform.values) {
        final builder = theme.builders[platform]!;
        expect(
          builder.runtimeType,
          animation.builder.runtimeType,
          reason: '${animation.value} on $platform',
        );
        if (animation == NavigationAnimation.zoom) {
          expect(builder, isA<ZoomPageTransitionsBuilder>());
        }
        if (animation == NavigationAnimation.none) {
          expect(builder.transitionDuration, Duration.zero);
          expect(builder.reverseTransitionDuration, Duration.zero);
        }
      }
    }
  });
}
