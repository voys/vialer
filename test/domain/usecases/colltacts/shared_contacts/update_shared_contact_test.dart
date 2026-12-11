import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/update_shared_contact.dart';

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

  test('updates the shared contact and tracks it', () async {
    await UpdateSharedContactUseCase()(
      uuid: 'contact-uuid',
      firstName: 'Jan',
      lastName: 'Jansen',
      company: null,
      phoneNumbers: [TestFactory.mobileNumber],
    );

    verifyInOrder([
      sharedContacts.updateSharedContact(
        'contact-uuid',
        'Jan',
        'Jansen',
        null,
        [
          TestFactory.mobileNumber,
        ],
      ),
      metrics.track('shared-contact-updated'),
    ]);
  });

  test('updates a contact to have no numbers', () async {
    await UpdateSharedContactUseCase()(
      uuid: 'contact-uuid',
      firstName: 'Jan',
      lastName: null,
      company: null,
    );

    verify(
      sharedContacts.updateSharedContact('contact-uuid', 'Jan', null, null),
    ).called(1);
  });

  test('does not track a contact that failed to be updated', () async {
    when(
      sharedContacts.updateSharedContact(any, any, any, any, any),
    ).thenAnswer((_) async => throw Exception('Error'));

    await expectLater(
      UpdateSharedContactUseCase()(
        uuid: 'contact-uuid',
        firstName: 'Jan',
        lastName: null,
        company: null,
      ),
      throwsException,
    );

    verifyZeroInteractions(metrics);
  });
}
