import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/domain/usecases/authentication/validate_password.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/change_password_page.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';
import '../settings_test_helpers.dart';

void main() {
  late MockAuthRepository authRepository;

  setUp(() {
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

  Future<void> pumpPage(WidgetTester tester) async {
    useTallScreen(tester);
    final user = await registerUserWithSettings();
    await tester.pumpSettingsWidget(
      const ChangePasswordPage(),
      mockSettingsCubit(SettingsState(user: user)),
      wrapInScaffold: false,
    );
  }

  Finder field(int index) => find.byType(TextField).at(index);

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save password'));
    await tester.pumpAndSettle();
  }

  testWidgets('asks for both passwords', (tester) async {
    await pumpPage(tester);

    await save(tester);

    expect(find.text('Please enter your current password.'), findsOneWidget);
    expect(find.text('Please enter your new password.'), findsOneWidget);
  });

  testWidgets('explains the password requirements', (tester) async {
    await pumpPage(tester);

    await tester.enterText(field(0), 'old-pass1');
    await tester.enterText(field(1), 'short');
    await save(tester);

    expect(find.text('Password does not meet requirements.'), findsOneWidget);
  });

  testWidgets('says the current password is wrong when rejected', (
    tester,
  ) async {
    when(
      authRepository.changePassword(
        email: anyNamed('email'),
        currentPassword: anyNamed('currentPassword'),
        newPassword: anyNamed('newPassword'),
      ),
    ).thenAnswer((_) async => false);
    await pumpPage(tester);

    await tester.enterText(field(0), 'wrong-pass1');
    await tester.enterText(field(1), 'new-pass1');
    await save(tester);

    expect(find.text('Your current password is invalid.'), findsOneWidget);
  });

  testWidgets('asks to log in again once changed', (tester) async {
    await pumpPage(tester);

    await tester.enterText(field(0), 'old-pass1');
    await tester.enterText(field(1), 'new-pass1');
    await save(tester);

    expect(find.text('Password succesfully changed.'), findsOneWidget);
    expect(
      find.text(
        'You have changed your password. Please login again with your new '
        'password.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('hides the passwords until revealed', (tester) async {
    await pumpPage(tester);

    expect(tester.widget<TextField>(field(0)).obscureText, isTrue);

    await tester.tap(find.byType(IconButton).first);
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(field(0)).obscureText, isFalse);
    expect(tester.widget<TextField>(field(1)).obscureText, isTrue);
  });
}
