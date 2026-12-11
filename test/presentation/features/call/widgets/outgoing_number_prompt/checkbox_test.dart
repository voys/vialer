import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/checkbox.dart';

import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  for (final checked in [false, true]) {
    testWidgets('tapping a ${checked ? '' : 'un'}checked box reports '
        '${!checked}', (tester) async {
      final changes = <bool>[];
      await tester.pumpLocalizedWidget(
        DoNotShowAgainCheckbox(checked: checked, onChanged: changes.add),
      );

      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, checked);

      await tester.tap(find.text("Don't ask me again"));

      expect(changes, [!checked]);
    });
  }

  testWidgets('explains where the number can be changed later', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      DoNotShowAgainCheckbox(checked: false, onChanged: (_) {}),
    );

    expect(
      find.text('You can change the number on the Profile page.'),
      findsOneWidget,
    );
  });
}
