import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/troubleshooting.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/echo_cancellation_calibration.dart';

import '../settings_test_helpers.dart';

void main() {
  Future<MockSettingsCubit> pumpPage(
    WidgetTester tester, {
    required bool useVoip,
  }) async {
    final user = await registerUserWithSettings(
      settings: {CallSetting.useVoip: useVoip},
    );
    final cubit = mockSettingsCubit(SettingsState(user: user));
    await tester.pumpSettingsWidget(
      TroubleshootingSubPage(cubit: cubit),
      cubit,
      wrapInScaffold: false,
    );
    return cubit;
  }

  testWidgets('calibrates echo cancellation when tapped', (tester) async {
    final cubit = await pumpPage(tester, useVoip: true);

    await tester.tap(find.byType(EchoCancellationCalibrationTile));

    verify(cubit.performEchoCancellationCalibration());
  });

  testWidgets('hides echo cancellation without VoIP', (tester) async {
    await pumpPage(tester, useVoip: false);

    expect(find.byType(EchoCancellationCalibrationTile), findsNothing);
  });
}
