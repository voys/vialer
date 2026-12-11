import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/business_availability/controllers/temporary_redirect/cubit.dart';
import 'package:vialer/presentation/features/business_availability/widgets/temporary_redirect/setting_tile.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../../onboarding/helpers.dart';

void main() {
  final destination = TemporaryRedirectDestination.voicemail(
    TestFactory.voicemailAccount(name: 'Sales'),
  );

  late StorageRepository storage;
  late MockBusinessAvailabilityRepository businessAvailability;

  void storeUser({TemporaryRedirect? redirect}) =>
      storage.user = TestFactory.user(
        permissions: {Permission.canChangeTemporaryRedirect},
        client: TestFactory.client().copyWith(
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

  Future<void> pumpTile(WidgetTester tester) async {
    final cubit = TemporaryRedirectCubit();
    addTearDown(cubit.close);
    await tester.pumpLocalizedWidget(
      BlocProvider.value(
        value: cubit,
        child: const TemporaryRedirectSettingTile(),
      ),
    );
  }

  testWidgets('offers to set up a redirect', (tester) async {
    await pumpTile(tester);

    expect(find.text('Set up temporary redirect'), findsOneWidget);
    expect(find.text('Stop redirect'), findsNothing);
  });

  testWidgets('offers to change or stop an active redirect', (tester) async {
    storeUser(
      redirect: TestFactory.temporaryRedirect(destination: destination),
    );
    await pumpTile(tester);

    expect(find.text('Change redirect'), findsOneWidget);
    expect(find.text('Stop redirect'), findsOneWidget);
    expect(
      find.text(
        'All incoming calls will follow the dial plan(s) and opening hours '
        'again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('stops the active redirect', (tester) async {
    final redirect = TestFactory.temporaryRedirect(destination: destination);
    storeUser(redirect: redirect);
    when(
      businessAvailability.getCurrentTemporaryRedirect(user: anyNamed('user')),
    ).thenAnswer((_) async => redirect);
    await pumpTile(tester);

    await tester.tap(find.text('Stop redirect'));
    await tester.pumpAndSettle();

    verify(
      businessAvailability.cancelTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: redirect,
      ),
    ).called(1);
  });
}
