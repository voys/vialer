import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/domain/usecases/authentication/change_password.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockAuthRepository auth;

  setUp(() async {
    await registerInMemoryStorage();
    auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);
  });

  void respondWith(bool success) => when(
    auth.changePassword(
      email: anyNamed('email'),
      currentPassword: anyNamed('currentPassword'),
      newPassword: anyNamed('newPassword'),
    ),
  ).thenAnswer((_) async => success);

  test('changes the password of the given email', () async {
    respondWith(true);

    final result = await ChangePasswordUseCase()(
      email: 'other@example.com',
      currentPassword: 'old-pass1',
      newPassword: 'new-pass1',
    );

    expect(result, isTrue);
    verify(
      auth.changePassword(
        email: 'other@example.com',
        currentPassword: 'old-pass1',
        newPassword: 'new-pass1',
      ),
    );
  });

  test('uses the email of the logged-in user by default', () async {
    respondWith(true);
    final user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    registerMock<AuthRepository>(auth);

    await ChangePasswordUseCase()(
      currentPassword: 'old-pass1',
      newPassword: 'new-pass1',
    );

    verify(
      auth.changePassword(
        email: user.email,
        currentPassword: 'old-pass1',
        newPassword: 'new-pass1',
      ),
    );
  });

  test('returns false when the password could not be changed', () async {
    respondWith(false);

    expect(
      await ChangePasswordUseCase()(
        email: 'user@example.com',
        currentPassword: 'old-pass1',
        newPassword: 'new-pass1',
      ),
      isFalse,
    );
  });
}
