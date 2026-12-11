import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/util/stylized_snack_bar.dart';

import '../../utils/widget_test_wrapper.dart';

void main() {
  Future<BuildContext> showDefaultSnackBar(
    WidgetTester tester, {
    Duration duration = const Duration(seconds: 4),
    Color? backgroundColor,
  }) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());
    showSnackBar(
      context,
      icon: const Icon(Icons.check),
      label: const Text('Saved'),
      duration: duration,
      backgroundColor: backgroundColor,
    );
    await tester.pumpAndSettle();
    return context;
  }

  testWidgets('shows the icon and label', (tester) async {
    await showDefaultSnackBar(tester);

    expect(find.text('Saved'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('uses the brand colors by default', (tester) async {
    final context = await showDefaultSnackBar(tester);
    final colors = context.brand.theme.colors;

    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.backgroundColor, colors.buttonBackground);
    final text = tester.widget<RichText>(
      find.descendant(of: find.text('Saved'), matching: find.byType(RichText)),
    );
    expect(text.text.style?.color, colors.raisedColoredButtonText);
  });

  testWidgets('uses a given background color', (tester) async {
    await showDefaultSnackBar(tester, backgroundColor: const Color(0xFF123456));

    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.backgroundColor, const Color(0xFF123456));
  });

  testWidgets('disappears after the duration', (tester) async {
    await showDefaultSnackBar(tester, duration: const Duration(seconds: 1));

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Saved'), findsNothing);
  });
}
