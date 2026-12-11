import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/ignore_battery_optimizations.dart';

import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('asks for the permission when switched on', (tester) async {
    bool? changedTo;
    await tester.pumpLocalizedWidget(
      IgnoreBatteryOptimizationsTile(
        hasIgnoreBatteryOptimizationsPermission: false,
        onChanged: (value) => changedTo = value,
      ),
    );

    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.tap(find.byType(Switch));

    expect(changedTo, isTrue);
  });

  testWidgets('cannot be switched off once granted', (tester) async {
    var changed = false;
    await tester.pumpLocalizedWidget(
      IgnoreBatteryOptimizationsTile(
        hasIgnoreBatteryOptimizationsPermission: true,
        onChanged: (_) => changed = true,
      ),
    );

    final batterySwitch = tester.widget<Switch>(find.byType(Switch));
    expect(batterySwitch.value, isTrue);
    expect(batterySwitch.onChanged, isNull);

    await tester.tap(find.byType(Switch));

    expect(changed, isFalse);
  });
}
