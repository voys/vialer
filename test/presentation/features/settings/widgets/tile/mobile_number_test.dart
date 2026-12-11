import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/dialog/edit_mobile_number_dialog.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/mobile_number.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';
import '../../settings_test_helpers.dart';

const _newNumber = '+31687654321';

void main() {
  late MockSettingsCubit cubit;

  setUp(() async {
    provideDummy<ValidationResult>(const ValidationResult.invalid());
    final phoneNumbers = MockPhoneNumberRepository();
    registerMock<PhoneNumberRepository>(phoneNumbers);
    when(
      phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
    ).thenAnswer(
      (invocation) async => ValidationResult.valid(
        pretty: invocation.positionalArguments.first as String,
        flat: invocation.positionalArguments.first as String,
        type: PhoneNumberType.mobile,
        callingCode: '31',
        countryCode: 'NL',
        location: 'Nederland',
      ),
    );
  });

  Future<void> pumpTile(WidgetTester tester, {String? mobileNumber}) async {
    final user = await registerUserWithSettings(
      settings: {
        CallSetting.mobileNumber: mobileNumber ?? TestFactory.mobileNumber,
      },
    );
    cubit = mockSettingsCubit(SettingsState(user: user));
    await tester.pumpSettingsWidget(
      SingleChildScrollView(child: MobileNumberTile(user)),
      cubit,
    );
  }

  testWidgets('shows the stored mobile number', (tester) async {
    await pumpTile(tester);

    expect(find.text(TestFactory.mobileNumber), findsOneWidget);
  });

  testWidgets('shows an empty number for a user without one', (tester) async {
    await pumpTile(tester, mobileNumber: '');

    expect(find.byType(MobileNumberTile), findsOneWidget);
  });

  testWidgets('opens the edit dialog with the current number', (
    tester,
  ) async {
    await pumpTile(tester);

    await tester.tap(find.text(TestFactory.mobileNumber));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<EditMobileNumberDialog>(find.byType(EditMobileNumberDialog))
          .initialValue,
      TestFactory.mobileNumber,
    );
  });

  testWidgets('saves the new number', (tester) async {
    await pumpTile(tester);

    await tester.tap(find.text(TestFactory.mobileNumber));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), _newNumber);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(cubit.canChangeRemoteSettings([CallSetting.mobileNumber]));
    verify(cubit.changeSetting<Object>(CallSetting.mobileNumber, _newNumber));
  });

  testWidgets('does not change anything when cancelled', (tester) async {
    await pumpTile(tester);

    await tester.tap(find.text(TestFactory.mobileNumber));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), _newNumber);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    verifyNever(cubit.changeSetting<Object>(any, any));
  });

  testWidgets('explains when the number cannot be saved offline', (
    tester,
  ) async {
    await pumpTile(tester);
    when(cubit.canChangeRemoteSettings(any)).thenAnswer((_) async => false);

    await tester.tap(find.text(TestFactory.mobileNumber));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), _newNumber);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('No internet connection'), findsOneWidget);
    verifyNever(cubit.changeSetting<Object>(any, any));
  });
}
