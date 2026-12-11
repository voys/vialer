import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/refresh/tasks/app_account.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/voip/app_account_repository.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockAppAccountRepository repository;
  late MockAuthRepository auth;

  setUp(() {
    repository = MockAppAccountRepository();
    registerMock<AppAccountRepository>(repository);
    auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);
  });

  test('sets the app account from the server', () async {
    final appAccount = TestFactory.appAccount();
    when(repository.get()).thenAnswer((_) async => appAccount);
    final user = TestFactory.user();

    final mutator = await const RefreshAppAccount()(user);

    expect(mutator(user).appAccount, appAccount);
  });

  test('removes the app account when the server has none', () async {
    final user = TestFactory.user(appAccount: TestFactory.appAccount());

    final mutator = await const RefreshAppAccount()(user);

    expect(mutator(user).appAccount, isNull);
    verifyNever(
      auth.updateAppAccount(
        useEncryption: anyNamed('useEncryption'),
        useOpus: anyNamed('useOpus'),
      ),
    );
  });

  test('does not update an app account that is configured correctly', () async {
    when(repository.get()).thenAnswer((_) async => TestFactory.appAccount());

    await const RefreshAppAccount()(TestFactory.user());

    verifyNever(
      auth.updateAppAccount(
        useEncryption: anyNamed('useEncryption'),
        useOpus: anyNamed('useOpus'),
      ),
    );
  });

  for (final (useEncryption, useOpus) in [(false, true), (true, false)]) {
    test(
      'enables encryption and opus when encryption is $useEncryption and '
      'opus is $useOpus',
      () async {
        when(repository.get()).thenAnswer(
          (_) async => TestFactory.appAccount(
            useEncryption: useEncryption,
            useOpus: useOpus,
          ),
        );

        await const RefreshAppAccount()(TestFactory.user());

        verify(auth.updateAppAccount(useEncryption: true, useOpus: true));
      },
    );
  }
}
