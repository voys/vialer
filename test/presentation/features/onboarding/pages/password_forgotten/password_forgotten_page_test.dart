import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/domain/usecases/authentication/request_new_password.dart';
import 'package:vialer/domain/usecases/authentication/validate_email.dart';
import 'package:vialer/presentation/features/onboarding/pages/password_forgotten/password_forgotten_page.dart';

import '../../../../../mocks.dart';
import '../../../../../utils/dependency_locator.dart';
import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  const email = 'jan@example.com';
  const success = "You've received an email to reset your password.";
  const wrongEmailFormat =
      'Check the email address: remove spaces and make sure @ and dots are in '
      'the right place.';

  late MockRequestNewPassword requestNewPassword;
  late List<String?> results;

  setUp(() {
    requestNewPassword = MockRequestNewPassword();
    registerMock<RequestNewPassword>(requestNewPassword);
    registerMock<ValidateEmail>(ValidateEmail());
    when(
      requestNewPassword(email: anyNamed('email')),
    ).thenAnswer((_) async => true);
    results = [];
  });

  /// Opens the page the way the login page does, recording what it pops with.
  Future<void> openPage(WidgetTester tester, {String email = email}) async {
    await tester.pumpLocalizedWidget(
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(
            await Navigator.of(context).push<String>(
              MaterialPageRoute(
                builder: (_) => PasswordForgottenPage(
                  emailController: TextEditingController(text: email),
                ),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tapReset(WidgetTester tester) async {
    await tester.tap(find.text('Reset password'));
    await tester.pumpAndSettle();
  }

  testWidgets('is filled in with the given email', (tester) async {
    await openPage(tester);

    expect(find.text(email), findsOneWidget);
  });

  testWidgets('requests a new password and closes with a message', (
    tester,
  ) async {
    await openPage(tester);

    await tapReset(tester);

    verify(requestNewPassword(email: email)).called(1);
    expect(find.byType(PasswordForgottenPage), findsNothing);
    expect(results, [success]);
  });

  testWidgets('requests a new password for an edited email', (tester) async {
    await openPage(tester, email: '');

    await tester.enterText(find.byKey(const Key('emailField')), email);
    await tapReset(tester);

    verify(requestNewPassword(email: email)).called(1);
  });

  testWidgets('shows an error for an invalid email', (tester) async {
    await openPage(tester, email: 'jan@');

    await tapReset(tester);

    expect(find.text(wrongEmailFormat), findsOneWidget);
    verifyNever(requestNewPassword(email: anyNamed('email')));
    expect(find.byType(PasswordForgottenPage), findsOneWidget);
  });

  testWidgets('shows an error and stays open when the request fails', (
    tester,
  ) async {
    when(
      requestNewPassword(email: anyNamed('email')),
    ).thenAnswer((_) async => false);
    await openPage(tester);

    await tapReset(tester);

    expect(
      find.text('Unfortunately, something went wrong. Please try again.'),
      findsOneWidget,
    );
    expect(find.byType(PasswordForgottenPage), findsOneWidget);
  });

  testWidgets('does not request twice while requesting', (tester) async {
    final response = Completer<bool>();
    when(
      requestNewPassword(email: anyNamed('email')),
    ).thenAnswer((_) => response.future);
    await openPage(tester);

    await tester.tap(find.text('Reset password'));
    await tester.pump();
    expect(find.text('Resetting password...'), findsOneWidget);
    await tester.tap(find.text('Resetting password...'));
    await tester.pump();

    verify(requestNewPassword(email: email)).called(1);
    response.complete(true);
    await tester.pumpAndSettle();
  });

  testWidgets('closes without a message', (tester) async {
    await openPage(tester);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.byType(PasswordForgottenPage), findsNothing);
    expect(results, [null]);
    verifyNever(requestNewPassword(email: anyNamed('email')));
  });
}
