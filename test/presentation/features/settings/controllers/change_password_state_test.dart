import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/domain/usecases/authentication/validate_password.dart';
import 'package:vialer/presentation/features/settings/controllers/change_password_state.dart';
import 'package:vialer/presentation/resources/localizations.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../settings_test_helpers.dart';

void main() {
  late User user;
  late MockAuthRepository authRepository;

  setUp(() async {
    user = await registerUserWithSettings();
    authRepository = MockAuthRepository();
    registerMock<AuthRepository>(authRepository);
    registerMock<ValidatePassword>(ValidatePassword());
    when(
      authRepository.changePassword(
        email: anyNamed('email'),
        currentPassword: anyNamed('currentPassword'),
        newPassword: anyNamed('newPassword'),
      ),
    ).thenAnswer((_) async => true);
  });

  ChangePasswordCubit createCubit() {
    final cubit = ChangePasswordCubit();
    addTearDown(cubit.close);
    return cubit;
  }

  test('starts without errors', () {
    final cubit = createCubit();

    expect(cubit.state.errorOldPassword, isEmpty);
    expect(cubit.state.errorNewPassword, isEmpty);
    expect(cubit.hasErrors, isFalse);
  });

  group('errors', () {
    test('has errors when only the old password has one', () {
      final cubit = createCubit()..setOldError('Wrong');

      expect(cubit.hasErrors, isTrue);
      expect(cubit.state.errorOldPassword, 'Wrong');
    });

    test('has errors when only the new password has one', () {
      final cubit = createCubit()..setNewError('Too short');

      expect(cubit.hasErrors, isTrue);
      expect(cubit.state.errorNewPassword, 'Too short');
    });

    test('has no errors once both are cleared', () {
      final cubit = createCubit()
        ..setOldError('Wrong')
        ..setNewError('Too short')
        ..clearOldError()
        ..clearNewError();

      expect(cubit.hasErrors, isFalse);
    });
  });

  group('savePasswordHandler', () {
    late BuildContext context;
    late ChangePasswordCubit cubit;

    Future<bool> save({
      required String oldPassword,
      required String newPassword,
    }) => cubit.savePasswordHandler(
      context: context,
      oldPassword: oldPassword,
      newPassword: newPassword,
    );

    Future<void> setUpWidget(WidgetTester tester) async {
      context = await tester.pumpLocalizedWidget(const SizedBox());
      cubit = createCubit();
    }

    testWidgets('changes the password of the logged-in user', (tester) async {
      await setUpWidget(tester);

      expect(
        await save(oldPassword: 'old-pass1', newPassword: 'new-pass1'),
        isTrue,
      );

      expect(cubit.hasErrors, isFalse);
      verify(
        authRepository.changePassword(
          email: user.email,
          currentPassword: 'old-pass1',
          newPassword: 'new-pass1',
        ),
      );
    });

    testWidgets('requires the current password', (tester) async {
      await setUpWidget(tester);

      expect(await save(oldPassword: '', newPassword: 'new-pass1'), isFalse);

      expect(
        cubit.state.errorOldPassword,
        context.msg.main.settings.changePassword.errors.oldPasswordEmpty,
      );
      expect(cubit.state.errorNewPassword, isEmpty);
      verifyNever(
        authRepository.changePassword(
          email: anyNamed('email'),
          currentPassword: anyNamed('currentPassword'),
          newPassword: anyNamed('newPassword'),
        ),
      );
    });

    testWidgets('requires a new password', (tester) async {
      await setUpWidget(tester);

      expect(await save(oldPassword: 'old-pass1', newPassword: ''), isFalse);

      expect(cubit.state.errorOldPassword, isEmpty);
      expect(
        cubit.state.errorNewPassword,
        context.msg.main.settings.changePassword.errors.newPasswordEmpty,
      );
    });

    testWidgets('reports both missing passwords at once', (tester) async {
      await setUpWidget(tester);

      expect(await save(oldPassword: '', newPassword: ''), isFalse);

      expect(
        cubit.state.errorOldPassword,
        context.msg.main.settings.changePassword.errors.oldPasswordEmpty,
      );
      expect(
        cubit.state.errorNewPassword,
        context.msg.main.settings.changePassword.errors.newPasswordEmpty,
      );
    });

    for (final password in ['abc1', 'abcdefgh', 'ABCDEF']) {
      testWidgets('rejects "$password" as not meeting the requirements', (
        tester,
      ) async {
        await setUpWidget(tester);

        expect(
          await save(oldPassword: 'old-pass1', newPassword: password),
          isFalse,
        );

        expect(
          cubit.state.errorNewPassword,
          context.msg.main.settings.changePassword.errors.invalidRequirements,
        );
      });
    }

    testWidgets('rejects reusing the current password', (tester) async {
      await setUpWidget(tester);

      expect(
        await save(oldPassword: 'same-pass1', newPassword: 'same-pass1'),
        isFalse,
      );

      expect(
        cubit.state.errorNewPassword,
        context.msg.main.settings.changePassword.errors.usingSameAsCurrent,
      );
    });

    testWidgets('blames the current password when the change fails', (
      tester,
    ) async {
      await setUpWidget(tester);
      when(
        authRepository.changePassword(
          email: anyNamed('email'),
          currentPassword: anyNamed('currentPassword'),
          newPassword: anyNamed('newPassword'),
        ),
      ).thenAnswer((_) async => false);

      expect(
        await save(oldPassword: 'wrong-pass1', newPassword: 'new-pass1'),
        isFalse,
      );

      expect(
        cubit.state.errorOldPassword,
        context.msg.main.settings.changePassword.errors.currentInvalid,
      );
      expect(cubit.state.errorNewPassword, isEmpty);
    });

    testWidgets('clears earlier errors on a new attempt', (tester) async {
      await setUpWidget(tester);
      await save(oldPassword: '', newPassword: '');

      expect(
        await save(oldPassword: 'old-pass1', newPassword: 'new-pass1'),
        isTrue,
      );

      expect(cubit.state.errorOldPassword, isEmpty);
      expect(cubit.state.errorNewPassword, isEmpty);
    });
  });
}
