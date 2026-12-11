import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/domain/usecases/authentication/request_new_password.dart';
import 'package:vialer/domain/usecases/authentication/validate_email.dart';
import 'package:vialer/presentation/features/onboarding/controllers/password_forgotten/riverpod.dart';
import 'package:vialer/presentation/features/onboarding/controllers/password_forgotten/state.dart';

import '../../../../../mocks.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  const email = 'jan@example.com';

  late MockRequestNewPassword requestNewPassword;
  late ProviderContainer container;
  late List<PasswordForgottenState> states;

  setUp(() {
    requestNewPassword = MockRequestNewPassword();
    registerMock<RequestNewPassword>(requestNewPassword);
    registerMock<ValidateEmail>(ValidateEmail());

    container = ProviderContainer();
    addTearDown(container.dispose);
    states = [];
    // Keeps the auto-disposed provider alive and records every state.
    container.listen(
      passwordForgottenProvider,
      (_, state) => states.add(state),
      fireImmediately: true,
    );
  });

  PasswordForgotten notifier() =>
      container.read(passwordForgottenProvider.notifier);

  test('starts out in the initial state', () {
    expect(states, [const PasswordForgottenState.initial()]);
  });

  test('does not submit an invalid email', () async {
    await notifier().requestNewPassword('jan@');

    expect(
      container.read(passwordForgottenProvider),
      const PasswordForgottenState.notSubmitted(hasValidEmailFormat: false),
    );
    verifyNever(requestNewPassword(email: anyNamed('email')));
  });

  test('does not submit an empty email', () async {
    await notifier().requestNewPassword('');

    expect(
      container.read(passwordForgottenProvider),
      const PasswordForgottenState.notSubmitted(hasValidEmailFormat: false),
    );
  });

  test('loads and then succeeds when the request is accepted', () async {
    when(
      requestNewPassword(email: anyNamed('email')),
    ).thenAnswer((_) async => true);

    await notifier().requestNewPassword(email);

    expect(states, const [
      PasswordForgottenState.initial(),
      PasswordForgottenState.loading(),
      PasswordForgottenState.success(),
    ]);
    verify(requestNewPassword(email: email)).called(1);
  });

  test('fails when the request is not accepted', () async {
    when(
      requestNewPassword(email: anyNamed('email')),
    ).thenAnswer((_) async => false);

    await notifier().requestNewPassword(email);

    expect(
      container.read(passwordForgottenProvider),
      const PasswordForgottenState.failure(),
    );
  });

  test('can be submitted again after correcting the email', () async {
    when(
      requestNewPassword(email: anyNamed('email')),
    ).thenAnswer((_) async => true);

    await notifier().requestNewPassword('jan');
    await notifier().requestNewPassword(email);

    expect(
      container.read(passwordForgottenProvider),
      const PasswordForgottenState.success(),
    );
  });
}
