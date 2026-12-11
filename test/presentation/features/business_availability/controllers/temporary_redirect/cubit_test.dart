import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_exception.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/business_availability/controllers/temporary_redirect/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../onboarding/helpers.dart';

void main() {
  final voicemail = TestFactory.voicemailAccount(name: 'Main');
  final otherVoicemail = TestFactory.voicemailAccount(name: 'Support');
  final destination = TemporaryRedirectDestination.voicemail(voicemail);
  final otherDestination = TemporaryRedirectDestination.voicemail(
    otherVoicemail,
  );
  final until = DateTime(2027, 3, 4, 17);

  late StorageRepository storage;
  late MockBusinessAvailabilityRepository businessAvailability;
  late EventBus eventBus;

  void storeUser({
    Iterable<VoicemailAccount> voicemailAccounts = const [],
    TemporaryRedirect? redirect,
  }) => storage.user = TestFactory.user(
    permissions: {Permission.canChangeTemporaryRedirect},
    client: TestFactory.client().copyWith(
      voicemailAccounts: () => voicemailAccounts,
      currentTemporaryRedirect: () => redirect,
    ),
  );

  setUp(() async {
    storage = await registerOnboardingDependencies();
    eventBus = dependencyLocator<EventBus>();
    businessAvailability =
        dependencyLocator<BusinessAvailabilityRepository>()
            as MockBusinessAvailabilityRepository;
    storeUser(voicemailAccounts: [voicemail, otherVoicemail]);
  });

  TemporaryRedirectCubit createCubit() {
    final cubit = TemporaryRedirectCubit();
    addTearDown(cubit.close);
    return cubit;
  }

  group('initial state', () {
    test('offers every voicemail account without a redirect', () {
      final state = createCubit().state;

      expect(state, isA<None>());
      expect(state.availableRedirectDestinations, [
        destination,
        otherDestination,
      ]);
    });

    test('offers nothing without voicemail accounts', () {
      storeUser();

      expect(createCubit().state.availableRedirectDestinations, isEmpty);
    });

    test('is active when the client has a redirect', () {
      final redirect = TestFactory.temporaryRedirect(destination: destination);
      storeUser(voicemailAccounts: [voicemail], redirect: redirect);

      final state = createCubit().state;

      expect(state, isA<Active>());
      expect((state as Active).redirect, redirect);
    });
  });

  group('when the redirect changes', () {
    test('becomes active with the new redirect', () async {
      final cubit = createCubit();
      final redirect = TestFactory.temporaryRedirect(destination: destination);

      eventBus.broadcast(TemporaryRedirectDidChangeEvent(current: redirect));
      await pumpEventQueue();

      expect(cubit.state, isA<Active>());
      expect((cubit.state as Active).redirect, redirect);
    });

    test('becomes inactive after stopping the redirect', () async {
      final redirect = TestFactory.temporaryRedirect(destination: destination);
      storeUser(voicemailAccounts: [voicemail], redirect: redirect);
      var current = redirect as TemporaryRedirect?;
      when(
        businessAvailability.getCurrentTemporaryRedirect(
          user: anyNamed('user'),
        ),
      ).thenAnswer((_) async => current);
      when(
        businessAvailability.cancelTemporaryRedirect(
          user: anyNamed('user'),
          temporaryRedirect: anyNamed('temporaryRedirect'),
        ),
      ).thenAnswer((_) async => current = null);
      final cubit = createCubit();

      await cubit.stopTemporaryRedirect();
      await pumpEventQueue();

      expect(cubit.state, isA<None>());
    });

    test('ignores changes after being closed', () async {
      final cubit = TemporaryRedirectCubit();
      await cubit.close();

      eventBus.broadcast(
        TemporaryRedirectDidChangeEvent(
          current: TestFactory.temporaryRedirect(),
        ),
      );
      await pumpEventQueue();

      expect(cubit.state, isA<None>());
    });
  });

  group('startOrUpdateCurrentTemporaryRedirect', () {
    test('starts a redirect to the voicemail', () async {
      await createCubit().startOrUpdateCurrentTemporaryRedirect(
        destination,
        until,
      );

      final redirect =
          verify(
                businessAvailability.createTemporaryRedirect(
                  user: anyNamed('user'),
                  temporaryRedirect: captureAnyNamed('temporaryRedirect'),
                ),
              ).captured.single
              as TemporaryRedirect;
      expect(redirect.destination, destination);
      expect(redirect.endsAt, until);
      expect(redirect.id, isNull);
    });

    test('becomes active once the new redirect is fetched', () async {
      final cubit = createCubit();
      final redirect = TestFactory.temporaryRedirect(destination: destination);
      when(
        businessAvailability.getCurrentTemporaryRedirect(
          user: anyNamed('user'),
        ),
      ).thenAnswer((_) async => redirect);

      await cubit.startOrUpdateCurrentTemporaryRedirect(destination, until);
      await pumpEventQueue();

      expect(cubit.state, isA<Active>());
      expect((cubit.state as Active).redirect, redirect);
    });

    test('refuses to redirect to an unknown destination', () {
      expect(
        () => createCubit().startOrUpdateCurrentTemporaryRedirect(
          const TemporaryRedirectDestination.unknown(),
          until,
        ),
        throwsA(isA<UnableToRedirectToUnknownDestination>()),
      );
    });

    test('updates the active redirect, keeping its id', () async {
      final redirect = TestFactory.temporaryRedirect(destination: destination);
      storeUser(voicemailAccounts: [voicemail], redirect: redirect);

      await createCubit().startOrUpdateCurrentTemporaryRedirect(
        otherDestination,
        until,
      );

      verify(
        businessAvailability.updateTemporaryRedirect(
          user: anyNamed('user'),
          temporaryRedirect: TemporaryRedirect(
            id: redirect.id,
            destination: otherDestination,
            endsAt: until,
          ),
        ),
      ).called(1);
      verifyNever(
        businessAvailability.createTemporaryRedirect(
          user: anyNamed('user'),
          temporaryRedirect: anyNamed('temporaryRedirect'),
        ),
      );
    });
  });

  group('stopTemporaryRedirect', () {
    test('cancels the current redirect', () async {
      final redirect = TestFactory.temporaryRedirect(destination: destination);
      when(
        businessAvailability.getCurrentTemporaryRedirect(
          user: anyNamed('user'),
        ),
      ).thenAnswer((_) async => redirect);

      await createCubit().stopTemporaryRedirect();

      verify(
        businessAvailability.cancelTemporaryRedirect(
          user: anyNamed('user'),
          temporaryRedirect: redirect,
        ),
      ).called(1);
    });

    test('does nothing without a current redirect', () async {
      await createCubit().stopTemporaryRedirect();

      verifyNever(
        businessAvailability.cancelTemporaryRedirect(
          user: anyNamed('user'),
          temporaryRedirect: anyNamed('temporaryRedirect'),
        ),
      );
    });
  });
}
