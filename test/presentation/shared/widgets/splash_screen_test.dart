import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/splash_screen.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  BoxDecoration decorationOf(WidgetTester tester) =>
      tester
              .widget<DecoratedBox>(
                find
                    .descendant(
                      of: find.byType(SplashScreen),
                      matching: find.byType(DecoratedBox),
                    )
                    .first,
              )
              .decoration
          as BoxDecoration;

  testWidgets('shows the brand logo on the brand gradient', (tester) async {
    final context = await tester.pumpLocalizedWidget(const SplashScreen());

    expect(find.byIcon(context.brand.theme.logo), findsOneWidget);
    expect(
      decorationOf(tester).gradient,
      context.brand.theme.splashScreenGradient,
    );
  });

  testWidgets('uses the given gradient and icon colour', (tester) async {
    const gradient = LinearGradient(colors: [Colors.red, Colors.blue]);

    await tester.pumpLocalizedWidget(
      const SplashScreen(gradient: gradient, iconColor: Colors.black),
    );

    expect(decorationOf(tester).gradient, gradient);
    expect(tester.widget<Icon>(find.byType(Icon)).color, Colors.black);
  });
}
