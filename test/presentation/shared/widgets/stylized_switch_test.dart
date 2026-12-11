import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/stylized_switch.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('shows a material switch on Android', (tester) async {
    await tester.pumpLocalizedWidget(
      StylizedSwitch(value: true, onChanged: (_) {}),
    );

    expect(find.byType(Switch), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('reports a toggle', (tester) async {
    bool? changedTo;
    await tester.pumpLocalizedWidget(
      StylizedSwitch(value: false, onChanged: (value) => changedTo = value),
    );

    await tester.tap(find.byType(StylizedSwitch));

    expect(changedTo, isTrue);
  });

  testWidgets('shows a cupertino switch on iOS', (tester) async {
    await tester.pumpLocalizedWidget(
      Builder(
        builder: (context) => Theme(
          data: Theme.of(context).copyWith(platform: TargetPlatform.iOS),
          child: StylizedSwitch(value: true, onChanged: (_) {}),
        ),
      ),
    );

    expect(find.byType(CupertinoSwitch), findsOneWidget);
  });
}
