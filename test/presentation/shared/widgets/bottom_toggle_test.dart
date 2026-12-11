import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/bottom_toggle.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('shows its name and initial value', (tester) async {
    await tester.pumpLocalizedWidget(
      BottomToggle(name: 'Online only', initialValue: true, onChanged: (_) {}),
    );

    expect(find.text('Online only'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('toggles and reports every change', (tester) async {
    final changes = <bool>[];
    await tester.pumpLocalizedWidget(
      BottomToggle(
        name: 'Online only',
        initialValue: false,
        onChanged: changes.add,
      ),
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(changes, [true, false]);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });
}
