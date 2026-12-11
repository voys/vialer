import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/dialog/edit_outgoing_number_dialog.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/outgoing_number.dart';

import '../../../../../test_factory.dart';
import '../../settings_test_helpers.dart';

void main() {
  final sales = TestFactory.outgoingNumber(description: 'Sales');
  final support = TestFactory.outgoingNumber(description: 'Support');

  late MockSettingsCubit cubit;

  Future<void> pumpTile(
    WidgetTester tester, {
    Set<Permission> permissions = const {Permission.canChangeOutgoingNumber},
    bool enabled = true,
    Iterable<OutgoingNumber> recentOutgoingNumbers = const [],
  }) async {
    final user = await registerUserWithSettings(
      user: TestFactory.user(
        permissions: permissions,
        client: TestFactory.client(outgoingNumbers: [sales, support]),
      ),
      settings: {CallSetting.outgoingNumber: sales},
    );
    cubit = mockSettingsCubit(SettingsState(user: user));
    await tester.pumpSettingsWidget(
      SingleChildScrollView(
        child: OutgoingNumberTile(
          user,
          enabled: enabled,
          recentOutgoingNumbers: recentOutgoingNumbers,
        ),
      ),
      cubit,
    );
  }

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.text('Sales'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the stored outgoing number', (tester) async {
    await pumpTile(tester);

    expect(find.text('Sales'), findsOneWidget);
  });

  testWidgets('can be edited with the permission', (tester) async {
    await pumpTile(tester);

    expect(_penIcon, findsOneWidget);

    await openDialog(tester);

    expect(find.byType(EditOutgoingNumberDialog), findsOneWidget);
  });

  testWidgets('cannot be edited without the permission', (tester) async {
    await pumpTile(tester, permissions: {});

    expect(_penIcon, findsNothing);

    await openDialog(tester);

    expect(find.byType(EditOutgoingNumberDialog), findsNothing);
  });

  testWidgets('saves the picked number', (tester) async {
    await pumpTile(tester);
    await openDialog(tester);

    await tester.tap(find.byType(DropdownButtonFormField<OutgoingNumber>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Support').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(cubit.changeSetting<Object>(CallSetting.outgoingNumber, support));
  });
}

// Only the pen is this size, the category icon is smaller.
final _penIcon = find.byWidgetPredicate(
  (widget) => widget is FaIcon && widget.size == 18,
);
