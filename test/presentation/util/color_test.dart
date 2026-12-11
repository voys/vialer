import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/util/color.dart';

import '../../test_factory.dart';
import '../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('gives the same number the same color', (tester) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());

    expect(
      calculateColorForPhoneNumber(context, TestFactory.mobileNumber),
      calculateColorForPhoneNumber(context, TestFactory.mobileNumber),
    );
  });

  testWidgets('keeps the hue of the brand color', (tester) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());
    final primary = HSLColor.fromColor(context.brand.theme.colors.primary);

    for (final number in ['1', '22', '333', TestFactory.mobileNumber]) {
      final color = HSLColor.fromColor(
        calculateColorForPhoneNumber(context, number),
      );

      expect(color.hue, closeTo(primary.hue, 1));
      expect(color.saturation, closeTo(primary.saturation, 0.01));
    }
  });

  testWidgets('keeps the lightness readable', (tester) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());

    for (var i = 0; i < 50; i++) {
      final color = HSLColor.fromColor(
        calculateColorForPhoneNumber(context, '$i'),
      );

      expect(color.lightness, inInclusiveRange(0.19, 0.81));
    }
  });

  testWidgets('varies the shade between numbers', (tester) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());

    final colors = {
      for (var i = 0; i < 50; i++) calculateColorForPhoneNumber(context, '$i'),
    };

    expect(colors.length, greaterThan(1));
  });
}
