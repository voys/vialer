import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_voicemail_accounts.dart';
import 'package:vialer/data/repositories/voicemail/voicemail_account_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockVoicemailAccountsRepository repository;

  setUp(() {
    repository = MockVoicemailAccountsRepository();
    registerMock<VoicemailAccountsRepository>(repository);
  });

  test('replaces the voicemail accounts of the client', () async {
    final user = TestFactory.user(
      permissions: {Permission.canViewVoicemailAccounts},
    );
    final accounts = [TestFactory.voicemailAccount()];
    when(
      repository.getVoicemailAccounts(user.client),
    ).thenAnswer((_) async => accounts);

    final mutator = await const RefreshClientVoicemailAccounts()(user);

    expect(mutator(user).client.voicemailAccounts, accounts);
  });

  test('does nothing without permission to view voicemail', () async {
    final user = TestFactory.user();

    final mutator = await const RefreshClientVoicemailAccounts()(user);

    expect(mutator(user), same(user));
    verifyNever(repository.getVoicemailAccounts(any));
  });
}
