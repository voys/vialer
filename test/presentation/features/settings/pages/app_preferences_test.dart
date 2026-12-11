import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/settings.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/app_preferences.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/ignore_battery_optimizations.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/link/troubleshooting.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/show_calls_in_native_recents.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/use_mobile_number_as_fallback.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/use_phone_ringtone.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/use_voip.dart';

import '../../../../test_factory.dart';
import '../settings_test_helpers.dart';

void main() {
  User voipUser() => TestFactory.user(appAccount: TestFactory.appAccount());

  Future<MockSettingsCubit> pumpPage(
    WidgetTester tester, {
    User? user,
    Settings settings = const {},
    bool iOS = false,
    bool isRateLimited = false,
  }) async {
    useTallScreen(tester);
    final storedUser = await registerUserWithSettings(
      user: user ?? voipUser(),
      settings: {
        CallSetting.mobileNumber: TestFactory.mobileNumber,
        ...settings,
      },
    );
    final cubit = mockSettingsCubit(
      SettingsState(user: storedUser, isRateLimited: isRateLimited),
    );
    const page = AppPreferencesSubPage();
    await tester.pumpSettingsWidget(
      iOS ? onIOS(page) : page,
      cubit,
      wrapInScaffold: false,
    );
    return cubit;
  }

  testWidgets('shows the VoIP settings to a VoIP user', (tester) async {
    await pumpPage(tester);

    expect(find.byType(UseVoipTile), findsOneWidget);
    expect(find.byType(UseMobileNumberAsFallbackTile), findsOneWidget);
    expect(find.byType(UsePhoneRingtoneTile), findsOneWidget);
    expect(find.text('Always show caller name'), findsOneWidget);
    expect(find.text('Remote logging'), findsOneWidget);
  });

  testWidgets('hides the VoIP settings without an app account', (
    tester,
  ) async {
    await pumpPage(tester, user: TestFactory.user());

    expect(find.byType(UseVoipTile), findsNothing);
    expect(find.byType(UsePhoneRingtoneTile), findsNothing);
  });

  testWidgets('hides the mobile fallback when VoIP is disabled', (
    tester,
  ) async {
    await pumpPage(tester, settings: {CallSetting.useVoip: false});

    expect(find.byType(UseMobileNumberAsFallbackTile), findsNothing);
  });

  testWidgets('disables the mobile fallback while rate limited', (
    tester,
  ) async {
    await pumpPage(tester, isRateLimited: true);

    expect(
      tester
          .widget<UseMobileNumberAsFallbackTile>(
            find.byType(UseMobileNumberAsFallbackTile),
          )
          .enabled,
      isFalse,
    );
  });

  testWidgets('offers the battery optimizations on Android', (tester) async {
    final cubit = await pumpPage(tester);

    expect(find.byType(ShowCallsInNativeRecentsTile), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(IgnoreBatteryOptimizationsTile),
        matching: find.byType(Switch),
      ),
    );

    verify(cubit.requestBatteryPermission());
  });

  testWidgets('offers the native recents on iOS', (tester) async {
    await pumpPage(tester, iOS: true);

    expect(find.byType(ShowCallsInNativeRecentsTile), findsOneWidget);
    expect(find.byType(IgnoreBatteryOptimizationsTile), findsNothing);
  });

  testWidgets('hides the native recents on iOS without VoIP', (tester) async {
    await pumpPage(tester, user: TestFactory.user(), iOS: true);

    expect(find.byType(ShowCallsInNativeRecentsTile), findsNothing);
  });

  testWidgets('hides troubleshooting until unlocked', (tester) async {
    await pumpPage(tester);

    expect(find.byType(TroubleshootingLinkTile), findsNothing);
  });

  testWidgets('shows troubleshooting once unlocked', (tester) async {
    await pumpPage(tester, settings: {AppSetting.showTroubleshooting: true});

    expect(find.byType(TroubleshootingLinkTile), findsOneWidget);
  });
}
