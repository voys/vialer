import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/colltacts/controllers/shared_contact_form/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/shared_contact_form/state.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../feature_test_utils.dart';

void main() {
  late MockSharedContactsRepository repository;
  late MockPhoneNumberRepository phoneNumbers;
  late MockMetricsRepository metrics;
  late SharedContactFormCubit cubit;

  setUp(() async {
    provideDummy<ValidationResult>(const ValidationResult.invalid());
    await registerFeatureDependencies();
    repository =
        dependencyLocator<SharedContactsRepository>()
            as MockSharedContactsRepository;
    phoneNumbers =
        dependencyLocator<PhoneNumberRepository>() as MockPhoneNumberRepository;
    metrics = dependencyLocator<MetricsRepository>() as MockMetricsRepository;
    cubit = SharedContactFormCubit();
    addTearDown(cubit.close);
  });

  void givenValidation(ValidationResult result) {
    when(
      phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
    ).thenAnswer((_) async => result);
  }

  const valid = ValidationResult.valid(
    pretty: '+31 6 12345678',
    flat: TestFactory.mobileNumber,
    type: PhoneNumberType.mobile,
    callingCode: '31',
    countryCode: 'NL',
    location: 'Nederland',
  );

  test('starts out idle', () {
    expect(cubit.state, const SharedContactFormState.idle());
  });

  group('validateText', () {
    late BuildContext context;

    Future<void> pump(WidgetTester tester) async =>
        context = await tester.pumpLocalizedWidget(const SizedBox());

    testWidgets('accepts a name', (tester) async {
      await pump(tester);

      expect(cubit.validateText('Jan', 'Jan', null, null, context), isNull);
    });

    testWidgets('accepts only a company name', (tester) async {
      await pump(tester);

      expect(
        cubit.validateText('Voys', null, '', 'Voys', context),
        isNull,
      );
    });

    testWidgets('requires a first name, last name or company', (
      tester,
    ) async {
      await pump(tester);

      expect(
        cubit.validateText('', '', null, '', context),
        'Please fill in the first, last, and / or company name of the '
        'contact.',
      );
    });

    testWidgets('accepts 255 characters', (tester) async {
      await pump(tester);
      final text = 'a' * 255;

      expect(cubit.validateText(text, text, null, null, context), isNull);
    });

    testWidgets('rejects more than 255 characters', (tester) async {
      await pump(tester);
      final text = 'a' * 256;

      expect(
        cubit.validateText(text, text, null, null, context),
        'Please shorten the name.',
      );
    });

    testWidgets('reports a too long text before missing names', (
      tester,
    ) async {
      await pump(tester);

      expect(
        cubit.validateText('a' * 256, null, null, null, context),
        'Please shorten the name.',
      );
    });
  });

  group('validatePhoneNumber', () {
    late BuildContext context;

    Future<void> pump(WidgetTester tester) async =>
        context = await tester.pumpLocalizedWidget(const SizedBox());

    testWidgets('accepts a valid number', (tester) async {
      await pump(tester);
      givenValidation(valid);

      expect(
        await cubit.validatePhoneNumber(TestFactory.mobileNumber, context),
        isNull,
      );
    });

    testWidgets('rejects a number the server considers invalid', (
      tester,
    ) async {
      await pump(tester);
      givenValidation(const ValidationResult.invalid());

      expect(
        await cubit.validatePhoneNumber('+3161234', context),
        'The phone number entered is not valid',
      );
    });

    testWidgets('accepts no number at all', (tester) async {
      await pump(tester);

      expect(await cubit.validatePhoneNumber(null, context), isNull);
      verifyZeroInteractions(phoneNumbers);
    });

    testWidgets('requires a country code for long numbers', (tester) async {
      await pump(tester);
      givenValidation(valid);

      expect(
        await cubit.validatePhoneNumber('0612345678', context),
        'Please include a country code (e.g. +31)',
      );
      verifyZeroInteractions(phoneNumbers);
    });

    testWidgets('leaves short numbers without country code to the server', (
      tester,
    ) async {
      await pump(tester);
      givenValidation(valid);

      expect(await cubit.validatePhoneNumber('201', context), isNull);
      verify(phoneNumbers.validate('201', acceptExtension: true)).called(1);
    });

    testWidgets('accepts 128 characters', (tester) async {
      await pump(tester);
      givenValidation(valid);

      expect(
        await cubit.validatePhoneNumber('+${'1' * 127}', context),
        isNull,
      );
    });

    testWidgets('rejects more than 128 characters', (tester) async {
      await pump(tester);

      expect(
        await cubit.validatePhoneNumber('+${'1' * 128}', context),
        'Please shorten the phone number.',
      );
    });
  });

  group('onSave', () {
    test('creates a new shared contact', () async {
      cubit.onSave(false, null, 'Jan', 'Jansen', 'Voys', [
        TestFactory.mobileNumber,
      ]);
      await pumpEventQueue();

      verify(
        repository.createSharedContact('Jan', 'Jansen', 'Voys', [
          TestFactory.mobileNumber,
        ]),
      ).called(1);
      verify(metrics.track('shared-contact-created')).called(1);
      expect(cubit.state, const SharedContactFormState.saved());
    });

    test('updates an existing shared contact', () async {
      cubit.onSave(true, 'uuid', 'Jan', null, null, null);
      await pumpEventQueue();

      verify(
        repository.updateSharedContact('uuid', 'Jan', null, null, []),
      ).called(1);
      verifyNever(repository.createSharedContact(any, any, any, any));
      verify(metrics.track('shared-contact-updated')).called(1);
      expect(cubit.state, const SharedContactFormState.saved());
    });

    test('is in progress while saving', () async {
      final states = <SharedContactFormState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      cubit.onSave(false, null, 'Jan', null, null, null);
      await pumpEventQueue();

      expect(states, const [
        SharedContactFormState.inProgress(),
        SharedContactFormState.saved(),
      ]);
    });

    test('keeps the entered values when saving fails', () async {
      when(
        repository.createSharedContact(any, any, any, any),
      ).thenThrow(Exception('Error'));

      cubit.onSave(false, null, 'Jan', 'Jansen', 'Voys', [
        TestFactory.mobileNumber,
      ]);
      await pumpEventQueue();

      expect(
        cubit.state,
        const SharedContactFormState.error(
          firstName: 'Jan',
          lastName: 'Jansen',
          company: 'Voys',
          phoneNumbers: [TestFactory.mobileNumber],
        ),
      );
      verifyNever(metrics.track(any));
    });
  });

  group('onDelete', () {
    test('deletes the shared contact', () async {
      cubit.onDelete('uuid');
      await pumpEventQueue();

      verify(repository.deleteSharedContact('uuid')).called(1);
      verify(metrics.track('shared-contact-deleted')).called(1);
      expect(cubit.state, const SharedContactFormState.deleted());
    });

    test('reports an error when deleting fails', () async {
      when(repository.deleteSharedContact(any)).thenThrow(Exception('Error'));

      cubit.onDelete('uuid');
      await pumpEventQueue();

      expect(cubit.state, const SharedContactFormState.error(uuid: 'uuid'));
    });
  });
}
