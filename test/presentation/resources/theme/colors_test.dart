import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/resources/theme/colors.dart';

import '../../../test_factory.dart';

void main() {
  group('defaults', () {
    const colors = Colors(
      primary: 1,
      primaryDark: 2,
      primaryLight: 3,
      primaryLighter: 4,
      splashScreen: 5,
      primaryGradientStart: 6,
      primaryGradientEnd: 7,
      onPrimary: 8,
    );

    test('derive from the primary color', () {
      expect(colors.textButtonForeground, colors.primary);
      expect(colors.buttonShade, colors.primary);
      expect(colors.appBarBackground, colors.primary);
      expect(colors.notificationBackground, colors.primary);
    });

    test('derive the button background from the light primary color', () {
      expect(colors.buttonBackground, colors.primaryLight);
    });

    test('derive the gradient foreground from onPrimary', () {
      expect(colors.onPrimaryGradient, colors.onPrimary);
    });

    test('can be overridden', () {
      const overridden = Colors(
        primary: 1,
        primaryDark: 2,
        primaryLight: 3,
        primaryLighter: 4,
        splashScreen: 5,
        primaryGradientStart: 6,
        primaryGradientEnd: 7,
        textButtonForeground: 9,
        buttonBackground: 10,
        notificationBackground: 11,
      );

      expect(overridden.textButtonForeground, 9);
      expect(overridden.buttonBackground, 10);
      expect(overridden.notificationBackground, 11);
    });
  });

  group('brand colors', () {
    const expected = {
      'vialer': Colors.vialer(),
      'vialerStaging': Colors.vialer(),
      'voys': Colors.voys(),
      'verbonden': Colors.verbonden(),
      'annabel': Colors.annabel(),
    };

    for (final MapEntry(key: identifier, value: colors) in expected.entries) {
      test('$identifier uses its own primary color', () {
        expect(
          TestFactory.brand(identifier: identifier).colors.primary,
          colors.primary,
        );
      });
    }

    test('every brand has a different primary color', () {
      expect(
        {
          const Colors.vialer().primary,
          const Colors.voys().primary,
          const Colors.verbonden().primary,
          const Colors.annabel().primary,
        },
        hasLength(4),
      );
    });

    test('vialer uses its primary color for buttons', () {
      const colors = Colors.vialer();

      expect(colors.buttonBackground, colors.primary);
    });

    test('throw for an unknown brand', () {
      expect(
        () => TestFactory.brand(identifier: 'unknown').colors,
        throwsUnsupportedError,
      );
    });
  });

  group('toJson', () {
    test('keeps the notificationBackground name the phone lib expects', () {
      final json = const Colors.vialer().toJson();

      expect(json['notificationBackground'], const Colors.vialer().primary);
    });

    test('contains every color as an int', () {
      final json = const Colors.voys().toJson();

      expect(json, isNotEmpty);
      expect(json.values, everyElement(isA<int>()));
    });
  });
}
