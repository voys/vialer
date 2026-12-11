import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_available_outgoing_numbers.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  test('replaces the outgoing numbers available to the client', () async {
    final repository = MockOutgoingNumbersRepository();
    registerMock<OutgoingNumbersRepository>(repository);
    final user = TestFactory.user(
      client: TestFactory.client(
        outgoingNumbers: [TestFactory.outgoingNumber()],
      ),
    );
    final latest = [TestFactory.outgoingNumber(), TestFactory.outgoingNumber()];
    when(
      repository.getOutgoingNumbersAvailableToClient(user.client),
    ).thenAnswer((_) async => latest);

    final mutator = await const RefreshClientAvailableOutgoingNumbers()(user);

    expect(mutator(user).client.outgoingNumbers, latest);
  });
}
