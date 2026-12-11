import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/remote_logging.dart';

import '../../settings_test_helpers.dart';

void main() {
  late MockSettingsCubit cubit;

  Future<void> pumpTile(
    WidgetTester tester, {
    bool remoteLogging = false,
    bool iOS = false,
  }) async {
    final user = await registerUserWithSettings(
      settings: {AppSetting.remoteLogging: remoteLogging},
    );
    cubit = mockSettingsCubit(SettingsState(user: user));
    final tile = RemoteLoggingTile(user);
    await tester.pumpSettingsWidget(iOS ? onIOS(tile) : tile, cubit);
  }

  Future<void> toggle(WidgetTester tester, {bool iOS = false}) async {
    await tester.tap(find.byType(iOS ? CupertinoSwitch : Switch));
    await tester.pumpAndSettle();
  }

  testWidgets('offers to send the saved logs when enabled', (tester) async {
    await pumpTile(tester);

    await toggle(tester);

    expect(find.text("Send today's app activity?"), findsOneWidget);
    verify(cubit.changeSetting(AppSetting.remoteLogging, true));
  });

  testWidgets('sends the saved logs when confirmed', (tester) async {
    await pumpTile(tester);
    await toggle(tester);

    await tester.tap(find.text('SEND ACTIVITY'));
    await tester.pumpAndSettle();

    verify(cubit.sendSavedLogsToRemote());
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('does not send the saved logs when denied', (tester) async {
    await pumpTile(tester);
    await toggle(tester);

    await tester.tap(find.text('NO, THANKS'));
    await tester.pumpAndSettle();

    verifyNever(cubit.sendSavedLogsToRemote());
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('just disables remote logging when switched off', (
    tester,
  ) async {
    await pumpTile(tester, remoteLogging: true);

    await toggle(tester);

    expect(find.byType(AlertDialog), findsNothing);
    verify(cubit.changeSetting(AppSetting.remoteLogging, false));
  });

  testWidgets('shows a Cupertino dialog on iOS', (tester) async {
    await pumpTile(tester, iOS: true);

    await toggle(tester, iOS: true);

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    await tester.tap(find.text('Send activity'));
    await tester.pumpAndSettle();

    verify(cubit.sendSavedLogsToRemote());
  });
}
