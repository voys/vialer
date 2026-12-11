import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/delete_shared_contact.dart';

import '../../../../mocks.dart';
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

  test('deletes the shared contact and tracks it', () async {
    await DeleteSharedContactUseCase()(uuid: 'contact-uuid');

    verifyInOrder([
      sharedContacts.deleteSharedContact('contact-uuid'),
      metrics.track('shared-contact-deleted'),
    ]);
  });

  test('does not track a contact that failed to be deleted', () async {
    when(
      sharedContacts.deleteSharedContact(any),
    ).thenAnswer((_) async => throw Exception('Error'));

    await expectLater(
      DeleteSharedContactUseCase()(uuid: 'contact-uuid'),
      throwsException,
    );

    verifyZeroInteractions(metrics);
  });
}
