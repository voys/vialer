import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/theme.dart';

import '../../../test_factory.dart';
import '../../../utils/widget_test_wrapper.dart';

void main() {
  final brand = TestFactory.brand();
  final theme = brand.theme;
  final colors = theme.colors;

  test('is cached', () {
    expect(brand.theme, same(theme));
  });

  test('uses the brand icon as logo', () {
    expect(theme.logo, brand.icon);
  });

  test('uses the primary colors in the theme data', () {
    expect(theme.themeData.primaryColor, colors.primary);
    expect(theme.themeData.primaryColorDark, colors.primaryDark);
    expect(theme.themeData.primaryColorLight, colors.primaryLight);
    expect(theme.themeData.textSelectionTheme.cursorColor, colors.primary);
  });

  test('uses the app bar colors', () {
    final appBarTheme = theme.themeData.appBarTheme;

    expect(appBarTheme.backgroundColor, colors.appBarBackground);
    expect(appBarTheme.titleTextStyle?.color, colors.appBarForeground);
    expect(appBarTheme.iconTheme?.color, colors.appBarForeground);
  });

  test('uses the gradient colors', () {
    expect(theme.primaryGradient.colors, [
      colors.primaryGradientStart,
      colors.primaryGradientEnd,
    ]);
    expect(theme.splashScreenGradient.colors, [
      colors.splashScreen,
      colors.splashScreen,
    ]);
  });

  group('navigation bar', () {
    final navigationBarTheme = theme.themeData.navigationBarTheme;

    test('highlights the selected label in bold primary', () {
      final style = navigationBarTheme.labelTextStyle!.resolve({
        WidgetState.selected,
      });

      expect(style?.color, colors.primary);
      expect(style?.fontWeight, FontWeight.bold);
    });

    test('shows unselected labels in grey', () {
      final style = navigationBarTheme.labelTextStyle!.resolve({});

      expect(style?.color, colors.grey6);
      expect(style?.fontWeight, isNot(FontWeight.bold));
    });

    test('shows the selected icon in white', () {
      final iconTheme = navigationBarTheme.iconTheme!.resolve({
        WidgetState.selected,
      });

      expect(iconTheme?.color, const Color(0xFFFFFFFF));
    });

    test('shows unselected icons in grey', () {
      expect(navigationBarTheme.iconTheme!.resolve({})?.color, colors.grey6);
    });
  });

  group('platform', () {
    Future<BuildContext> pumpForPlatform(
      WidgetTester tester,
      TargetPlatform platform,
    ) async {
      late BuildContext context;
      await tester.pumpLocalizedWidget(
        Theme(
          data: ThemeData(platform: platform),
          child: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      return context;
    }

    testWidgets('is Android', (tester) async {
      final context = await pumpForPlatform(tester, TargetPlatform.android);

      expect(context.isAndroid, isTrue);
      expect(context.isIOS, isFalse);
    });

    testWidgets('is iOS', (tester) async {
      final context = await pumpForPlatform(tester, TargetPlatform.iOS);

      expect(context.isIOS, isTrue);
      expect(context.isAndroid, isFalse);
    });
  });
}
