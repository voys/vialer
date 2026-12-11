import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/user.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/outgoing_number.dart';

import '../../../../test_factory.dart';
import '../settings_test_helpers.dart';

void main() {
  late MockSettingsCubit cubit;

  Future<void> pumpPage(
    WidgetTester tester, {
    bool isApplyingChanges = false,
  }) async {
    useTallScreen(tester);
    final user = await registerUserWithSettings(
      user: TestFactory.user(
        firstName: 'Jan',
        lastName: 'Jansen',
        email: 'jan@example.com',
      ),
      settings: {
        CallSetting.mobileNumber: TestFactory.mobileNumber,
        CallSetting.outgoingNumber: TestFactory.outgoingNumber(),
      },
    );
    cubit = mockSettingsCubit(
      SettingsState(user: user, isApplyingChanges: isApplyingChanges),
    );
    await tester.pumpSettingsWidget(
      const UserSubPage(),
      cubit,
      wrapInScaffold: false,
    );
  }

  testWidgets('shows the account of the user', (tester) async {
    await pumpPage(tester);

    expect(find.text('Jan Jansen'), findsOneWidget);
    expect(find.text(TestFactory.mobileNumber), findsOneWidget);
    expect(find.text('jan@example.com'), findsOneWidget);
    expect(find.text('CHANGE PASSWORD'), findsOneWidget);
  });

  testWidgets('disables the outgoing number while applying changes', (
    tester,
  ) async {
    await pumpPage(tester, isApplyingChanges: true);

    expect(
      tester
          .widget<OutgoingNumberTile>(find.byType(OutgoingNumberTile))
          .enabled,
      isFalse,
    );
  });

  testWidgets('logs out and shows progress meanwhile', (tester) async {
    await pumpPage(tester);
    final logout = Completer<void>();
    when(cubit.logout()).thenAnswer((_) => logout.future);

    await tester.tap(find.text('Log out'));
    await tester.pump();

    verify(cubit.logout());
    expect(find.text('Log out'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    logout.complete();
    await tester.pump();

    expect(find.text('Log out'), findsOneWidget);
  });
}
