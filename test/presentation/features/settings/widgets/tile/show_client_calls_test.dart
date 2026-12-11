import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/show_client_calls.dart';
import 'package:vialer/presentation/resources/localizations.dart';

import '../../../../../test_factory.dart';
import '../../settings_test_helpers.dart';

void main() {
  Future<(MockSettingsCubit, BuildContext)> pumpTile(
    WidgetTester tester, {
    required Set<Permission> permissions,
  }) async {
    final user = await registerUserWithSettings(
      user: TestFactory.user(permissions: permissions),
    );
    final cubit = mockSettingsCubit(SettingsState(user: user));
    final context = await tester.pumpSettingsWidget(
      ShowClientCallsTile(user),
      cubit,
    );
    return (cubit, context);
  }

  testWidgets('can be toggled with the permission', (tester) async {
    final (cubit, context) = await pumpTile(
      tester,
      permissions: {Permission.canSeeClientCalls},
    );

    expect(
      find.text(
        context.msg.main.settings.list.calling.showClientCalls.description,
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    verify(cubit.changeSetting(AppSetting.showClientCalls, true));
  });

  testWidgets('explains and is disabled without the permission', (
    tester,
  ) async {
    final (cubit, context) = await pumpTile(tester, permissions: {});

    expect(
      find.text(
        context.msg.main.settings.list.calling.showClientCalls.noPermission,
      ),
      findsOneWidget,
    );
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    verifyNever(cubit.changeSetting<bool>(any, any));
  });
}
