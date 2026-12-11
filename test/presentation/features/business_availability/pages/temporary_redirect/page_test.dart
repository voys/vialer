import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/business_availability/controllers/temporary_redirect/cubit.dart';
import 'package:vialer/presentation/features/business_availability/pages/temporary_redirect/page.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../../onboarding/helpers.dart';

void main() {
  final voicemail = TestFactory.voicemailAccount(name: 'Sales');
  final destination = TemporaryRedirectDestination.voicemail(voicemail);

  late StorageRepository storage;
  late MockBusinessAvailabilityRepository businessAvailability;

  void storeUser({TemporaryRedirect? redirect}) =>
      storage.user = TestFactory.user(
        permissions: {Permission.canChangeTemporaryRedirect},
        client: TestFactory.client().copyWith(
          voicemailAccounts: () => [voicemail],
          currentTemporaryRedirect: () => redirect,
        ),
      );

  setUp(() async {
    storage = await registerOnboardingDependencies();
    businessAvailability =
        dependencyLocator<BusinessAvailabilityRepository>()
            as MockBusinessAvailabilityRepository;
    storeUser();
  });

  /// Opens the page the way the settings do.
  Future<void> openPage(WidgetTester tester) async {
    final cubit = TemporaryRedirectCubit();
    addTearDown(cubit.close);
    await tester.pumpLocalizedWidget(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => BlocProvider.value(
                value: cubit,
                child: const TemporaryRedirectPickerPage(),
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

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('starts a redirect and closes', (tester) async {
    await openPage(tester);

    expect(find.text('Temporary redirect'), findsOneWidget);
    await tapText(tester, 'Start redirect');

    verify(
      businessAvailability.createTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: argThat(
          isA<TemporaryRedirect>().having(
            (redirect) => redirect.destination,
            'destination',
            destination,
          ),
          named: 'temporaryRedirect',
        ),
      ),
    ).called(1);
    expect(find.byType(TemporaryRedirectPickerPage), findsNothing);
  });

  testWidgets('changes the active redirect and closes', (tester) async {
    final redirect = TestFactory.temporaryRedirect(
      destination: destination,
      endsAt: DateTime.now().add(const Duration(days: 1)),
    );
    storeUser(redirect: redirect);
    await openPage(tester);

    await tapText(tester, 'Change redirect');

    verify(
      businessAvailability.updateTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: redirect,
      ),
    ).called(1);
    expect(find.byType(TemporaryRedirectPickerPage), findsNothing);
  });

  testWidgets('stops the active redirect and closes', (tester) async {
    final redirect = TestFactory.temporaryRedirect(destination: destination);
    storeUser(redirect: redirect);
    when(
      businessAvailability.getCurrentTemporaryRedirect(user: anyNamed('user')),
    ).thenAnswer((_) async => redirect);
    await openPage(tester);

    await tapText(tester, 'Stop ongoing redirect');

    verify(
      businessAvailability.cancelTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: redirect,
      ),
    ).called(1);
    expect(find.byType(TemporaryRedirectPickerPage), findsNothing);
  });

  testWidgets('offers no stop without an active redirect', (tester) async {
    await openPage(tester);

    expect(find.text('Stop ongoing redirect'), findsNothing);
  });

  testWidgets('closes without changes when cancelled', (tester) async {
    await openPage(tester);

    await tapText(tester, 'Cancel');

    expect(find.byType(TemporaryRedirectPickerPage), findsNothing);
    verifyNever(
      businessAvailability.createTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: anyNamed('temporaryRedirect'),
      ),
    );
  });
}
