import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/dialog/edit_mobile_number_dialog.dart';

import '../../../../../../mocks.dart';
import '../../../../../../test_factory.dart';
import '../../../../../../utils/dependency_locator.dart';
import '../../../../../../utils/widget_test_wrapper.dart';

const _otherMobileNumber = '+31687654321';

const help = 'Please enter the phone number similar to +31612345678';

ValidationResult _validMobile(String number) => ValidationResult.valid(
  pretty: number,
  flat: number,
  type: PhoneNumberType.mobile,
  callingCode: '31',
  countryCode: 'NL',
  location: 'Nederland',
);

void main() {
  late MockPhoneNumberRepository phoneNumbers;

  setUp(() {
    provideDummy<ValidationResult>(const ValidationResult.invalid());
    phoneNumbers = MockPhoneNumberRepository();
    registerMock<PhoneNumberRepository>(phoneNumbers);
    when(
      phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
    ).thenAnswer((invocation) async {
      final number = invocation.positionalArguments.first as String;
      return [TestFactory.mobileNumber, _otherMobileNumber].contains(number)
          ? _validMobile(number)
          : const ValidationResult.invalid();
    });
  });

  /// Shows the dialog and returns what it was closed with.
  Future<Future<String?>> showEditDialog(
    WidgetTester tester, {
    String initialValue = TestFactory.mobileNumber,
  }) async {
    await tester.pumpLocalizedWidget(const SizedBox());
    final result = showDialog<String>(
      context: tester.element(find.byType(SizedBox)),
      builder: (_) => EditMobileNumberDialog(initialValue: initialValue),
    );
    await tester.pumpAndSettle();
    return result;
  }

  TextButton saveButton(WidgetTester tester) => tester.widget<TextButton>(
    find.widgetWithText(TextButton, 'Save'),
  );

  testWidgets('starts with the current number', (tester) async {
    await showEditDialog(tester);

    expect(find.text(TestFactory.mobileNumber), findsOneWidget);
    expect(find.text(help), findsNothing);
    expect(saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('validates strictly without accepting extensions', (
    tester,
  ) async {
    await showEditDialog(tester);

    verify(
      phoneNumbers.validate(TestFactory.mobileNumber),
    );
  });

  testWidgets('cannot save an empty number', (tester) async {
    await showEditDialog(tester, initialValue: '');

    expect(find.text(help), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('adds a plus while typing', (tester) async {
    await showEditDialog(tester, initialValue: '');

    await tester.enterText(find.byType(TextFormField), '31');
    await tester.pumpAndSettle();

    expect(find.text('+31'), findsOneWidget);
  });

  testWidgets('keeps a single plus', (tester) async {
    await showEditDialog(tester, initialValue: '');

    await tester.enterText(find.byType(TextFormField), '+31');
    await tester.pumpAndSettle();

    expect(find.text('+31'), findsOneWidget);
  });

  testWidgets('shows help and disables saving for an invalid number', (
    tester,
  ) async {
    await showEditDialog(tester);

    await tester.enterText(find.byType(TextFormField), '+3161');
    await tester.pumpAndSettle();

    expect(find.text(help), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('saves a valid new number', (tester) async {
    final result = await showEditDialog(tester);

    await tester.enterText(find.byType(TextFormField), _otherMobileNumber);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(await result, _otherMobileNumber);
  });

  testWidgets('returns nothing when cancelled', (tester) async {
    final result = await showEditDialog(tester);

    await tester.enterText(find.byType(TextFormField), _otherMobileNumber);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await result, isNull);
  });
}
