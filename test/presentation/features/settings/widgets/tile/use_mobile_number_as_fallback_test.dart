import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/use_mobile_number_as_fallback.dart';

import '../../../../../test_factory.dart';
import '../../settings_test_helpers.dart';

void main() {
  Future<MockSettingsCubit> pumpTile(
    WidgetTester tester, {
    Set<Permission> permissions = const {
      Permission.canChangeMobileNumberFallback,
    },
    bool enabled = true,
    bool useMobileNumberAsFallback = false,
  }) async {
    final user = await registerUserWithSettings(
      user: TestFactory.user(permissions: permissions),
      settings: {
        CallSetting.mobileNumber: TestFactory.mobileNumber,
        CallSetting.useMobileNumberAsFallback: useMobileNumberAsFallback,
      },
    );
    final cubit = mockSettingsCubit(SettingsState(user: user));
    await tester.pumpSettingsWidget(
      UseMobileNumberAsFallbackTile(user, enabled: enabled),
      cubit,
    );
    return cubit;
  }

  Switch fallbackSwitch(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch));

  testWidgets('mentions the mobile number that calls fall back to', (
    tester,
  ) async {
    await pumpTile(tester);

    expect(find.textContaining(TestFactory.mobileNumber), findsOneWidget);
  });

  testWidgets('shows whether the fallback is used', (tester) async {
    await pumpTile(tester, useMobileNumberAsFallback: true);

    expect(fallbackSwitch(tester).value, isTrue);
  });

  testWidgets('changes the fallback when toggled', (tester) async {
    final cubit = await pumpTile(tester);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    verify(cubit.changeSetting(CallSetting.useMobileNumberAsFallback, true));
  });

  testWidgets('is disabled without the permission', (tester) async {
    await pumpTile(tester, permissions: {});

    expect(fallbackSwitch(tester).onChanged, isNull);
  });

  testWidgets('is disabled while remote settings are not allowed', (
    tester,
  ) async {
    await pumpTile(tester, enabled: false);

    expect(fallbackSwitch(tester).onChanged, isNull);
  });
}
