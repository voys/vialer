import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/create_shared_contact.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockSharedContactsRepository sharedContacts;
  late MockMetricsRepository metrics;

  setUp(() {
    sharedContacts = MockSharedContactsRepository();
    registerMock<SharedContactsRepository>(sharedContacts);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  test('creates the shared contact and tracks it', () async {
    await CreateSharedContactUseCase()(
      firstName: 'Jan',
      lastName: 'Jansen',
      company: 'Voys',
      phoneNumbers: [TestFactory.mobileNumber, '+31201234567'],
    );

    verifyInOrder([
      sharedContacts.createSharedContact('Jan', 'Jansen', 'Voys', [
        TestFactory.mobileNumber,
        '+31201234567',
      ]),
      metrics.track('shared-contact-created'),
    ]);
  });

  test('creates a contact with only a company and no numbers', () async {
    await CreateSharedContactUseCase()(
      firstName: null,
      lastName: null,
      company: 'Voys',
    );

    verify(
      sharedContacts.createSharedContact(null, null, 'Voys'),
    ).called(1);
  });

  test('does not track a contact that failed to be created', () async {
    when(
      sharedContacts.createSharedContact(any, any, any, any),
    ).thenAnswer((_) async => throw Exception('Error'));

    await expectLater(
      CreateSharedContactUseCase()(
        firstName: 'Jan',
        lastName: null,
        company: null,
      ),
      throwsException,
    );

    verifyZeroInteractions(metrics);
  });
}
