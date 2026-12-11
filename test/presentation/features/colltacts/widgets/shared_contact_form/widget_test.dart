import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/colltacts/pages/add_shared_contact/page.dart';
import 'package:vialer/presentation/features/colltacts/widgets/edit_shared_contact/page.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../feature_test_utils.dart';

void main() {
  late MockSharedContactsRepository repository;
  late MockPhoneNumberRepository phoneNumbers;
  late int saves;
  late int deletes;

  setUp(() async {
    provideDummy<ValidationResult>(const ValidationResult.invalid());
    await registerFeatureDependencies();
    repository =
        dependencyLocator<SharedContactsRepository>()
            as MockSharedContactsRepository;
    phoneNumbers =
        dependencyLocator<PhoneNumberRepository>() as MockPhoneNumberRepository;
    when(
      phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
    ).thenAnswer((invocation) async {
      final number = invocation.positionalArguments.first as String;
      return number.length > 8
          ? ValidationResult.valid(
              pretty: number,
              flat: number,
              type: PhoneNumberType.mobile,
              callingCode: '31',
              countryCode: 'NL',
              location: 'Nederland',
            )
          : const ValidationResult.invalid();
    });
    saves = 0;
    deletes = 0;
  });

  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    final cubits = ColltactCubits();
    addTearDown(cubits.close);
    await tester.pumpLocalizedWidget(cubits.provide(page));
    await tester.pumpAndSettle();
  }

  Future<void> pumpAdd(WidgetTester tester, {SharedContact? prefill}) =>
      pumpPage(
        tester,
        AddSharedContactPage(onSave: () => saves++, prefill: prefill),
      );

  Future<void> pumpEdit(WidgetTester tester, SharedContact contact) => pumpPage(
    tester,
    EditSharedContactPage(
      sharedContact: contact,
      onSave: () => saves++,
      onDelete: () => deletes++,
    ),
  );

  final firstName = find.byType(TextFormField).at(0);
  final phoneNumber = find.byType(TextFormField).at(3);

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  group('adding', () {
    testWidgets('requires a name or company', (tester) async {
      await pumpAdd(tester);

      await save(tester);

      expect(
        find.text(
          'Please fill in the first, last, and / or company name of the '
          'contact.',
        ),
        findsWidgets,
      );
      verifyNever(repository.createSharedContact(any, any, any, any));
    });

    testWidgets('creates a shared contact with a name only', (tester) async {
      await pumpAdd(tester);

      await tester.enterText(firstName, 'Jan');
      await save(tester);

      verify(repository.createSharedContact('Jan', null, null, [])).called(1);
      expect(saves, 1);
    });

    testWidgets('creates a shared contact with a phone number', (
      tester,
    ) async {
      await pumpAdd(tester);

      await tester.enterText(firstName, 'Jan');
      await tester.enterText(phoneNumber, TestFactory.mobileNumber);
      await tester.pumpAndSettle();
      await save(tester);

      verify(
        repository.createSharedContact('Jan', null, null, [
          TestFactory.mobileNumber,
        ]),
      ).called(1);
    });

    testWidgets('rejects an invalid phone number', (tester) async {
      await pumpAdd(tester);

      await tester.enterText(firstName, 'Jan');
      await tester.enterText(phoneNumber, '+3161');
      await tester.pumpAndSettle();
      await save(tester);

      expect(
        find.text('The phone number entered is not valid'),
        findsOneWidget,
      );
      verifyNever(repository.createSharedContact(any, any, any, any));
    });

    testWidgets('saves the prefilled values', (tester) async {
      await pumpAdd(
        tester,
        prefill: TestFactory.sharedContact(
          givenName: 'Jan',
          familyName: 'Jansen',
          phoneNumbers: [
            TestFactory.sharedContactPhoneNumber(
              phoneNumberFlat: TestFactory.mobileNumber,
            ),
          ],
        ),
      );

      await save(tester);

      verify(
        repository.createSharedContact('Jan', 'Jansen', null, [
          TestFactory.mobileNumber,
        ]),
      ).called(1);
    });

    testWidgets('shows an error and keeps the form when saving fails', (
      tester,
    ) async {
      when(
        repository.createSharedContact(any, any, any, any),
      ).thenThrow(Exception('Error'));
      await pumpAdd(tester);

      await tester.enterText(firstName, 'Jan');
      await save(tester);

      expect(
        find.text('Unfortunately, something went wrong. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Jan'), findsOneWidget);
      expect(saves, 0);
    });

    testWidgets('adds extra phone number fields up to the maximum', (
      tester,
    ) async {
      await pumpAdd(tester);

      for (var i = 0; i < 9; i++) {
        await tester.ensureVisible(find.text('Extra phone number'));
        await tester.tap(find.text('Extra phone number'));
        await tester.pumpAndSettle();
      }

      // Three name fields and ten phone number fields.
      expect(find.byType(TextFormField), findsNWidgets(13));
      expect(find.text('Extra phone number'), findsNothing);
    });
  });

  group('editing', () {
    final contact = TestFactory.sharedContact(
      id: 'uuid',
      givenName: 'Piet',
      familyName: 'Jansen',
      phoneNumbers: [
        TestFactory.sharedContactPhoneNumber(
          phoneNumberFlat: TestFactory.mobileNumber,
        ),
        TestFactory.sharedContactPhoneNumber(phoneNumberFlat: '+31201234567'),
      ],
    );

    testWidgets('shows a field for each phone number', (tester) async {
      await pumpEdit(tester, contact);

      expect(find.byType(TextFormField), findsNWidgets(5));
      expect(find.text('Piet'), findsOneWidget);
    });

    testWidgets('updates the contact', (tester) async {
      await pumpEdit(tester, contact);

      await tester.enterText(firstName, 'Pieter');
      await save(tester);

      verify(
        repository.updateSharedContact('uuid', 'Pieter', 'Jansen', null, [
          TestFactory.mobileNumber,
          '+31201234567',
        ]),
      ).called(1);
      expect(saves, 1);
    });

    testWidgets('removes a deleted phone number', (tester) async {
      await pumpEdit(tester, contact);

      await tester.tap(find.byType(OutlinedButton).first);
      await tester.pumpAndSettle();
      await save(tester);

      verify(
        repository.updateSharedContact('uuid', 'Piet', 'Jansen', null, [
          TestFactory.mobileNumber,
        ]),
      ).called(1);
    });

    testWidgets('deletes the contact after confirming', (tester) async {
      await pumpEdit(tester, contact);

      await tester.ensureVisible(find.text('Delete'));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete shared contact?'), findsOneWidget);
      expect(
        find.text(
          "Piet Jansen will be deleted from your colleagues' and your "
          'shared contacts.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      verify(repository.deleteSharedContact('uuid')).called(1);
      expect(deletes, 1);
    });

    testWidgets('does not delete when cancelled', (tester) async {
      await pumpEdit(tester, contact);

      await tester.ensureVisible(find.text('Delete'));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(repository.deleteSharedContact(any));
      expect(deletes, 0);
    });
  });
}
