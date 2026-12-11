import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/web_view/navigation_controls.dart';

import '../../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('disables back, forward and reload until the web view is ready', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(const NavigationControls(null));

    final buttons = tester.widgetList<IconButton>(find.byType(IconButton));

    expect(buttons, hasLength(3));
    expect(buttons.map((button) => button.onPressed), everyElement(isNull));
  });
}
