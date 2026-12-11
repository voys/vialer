import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/util/context_extensions.dart';

import '../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('colors are the colors of the brand theme', (tester) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());

    expect(context.colors, same(context.brand.theme.colors));
  });

  group('hasKeyboardDismissAsParent', () {
    testWidgets('is true inside KeyboardDismissOnTap', (tester) async {
      late BuildContext context;
      await tester.pumpLocalizedWidget(
        KeyboardDismissOnTap(
          child: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(context.hasKeyboardDismissAsParent, isTrue);
    });

    testWidgets('is false without KeyboardDismissOnTap', (tester) async {
      final context = await tester.pumpLocalizedWidget(const SizedBox());

      expect(context.hasKeyboardDismissAsParent, isFalse);
    });
  });
}
