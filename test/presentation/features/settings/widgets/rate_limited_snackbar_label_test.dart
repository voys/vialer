import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/settings/widgets/rate_limited_snackbar_label.dart';

import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('shows how long until the setting can be saved again', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      RateLimitedSnackbarLabel(
        expiresAt: DateTime.now().add(
          const Duration(seconds: 30, milliseconds: 500),
        ),
      ),
      brand: TestFactory.brand(appName: 'Vialer'),
    );

    // Real time passes while pumping, which can take more than the extra half
    // second on CI.
    expect(
      find.textContaining(
        RegExp(
          r'^Vialer could not save the setting\. Sorry, please try again in '
          r'(29|30) seconds\.$',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('never counts below zero', (tester) async {
    await tester.pumpLocalizedWidget(
      RateLimitedSnackbarLabel(
        expiresAt: DateTime.now().subtract(const Duration(seconds: 5)),
      ),
    );

    expect(find.textContaining('try again in 0 seconds'), findsOneWidget);
  });

  testWidgets('stops counting once removed', (tester) async {
    await tester.pumpLocalizedWidget(
      RateLimitedSnackbarLabel(
        expiresAt: DateTime.now().add(const Duration(minutes: 1)),
      ),
    );

    await tester.pumpLocalizedWidget(const Text(''));
    await tester.pump(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
  });
}
