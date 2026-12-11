import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/opening_hours_basic/opening_hours.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_available_outgoing_numbers.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_opening_hours_modules.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_temporary_redirect.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_voicemail_accounts.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_voip_config.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';
import 'package:vialer/data/repositories/calling/voip/client_voip_config_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/opening_hours_basic/opening_hours_repository.dart';
import 'package:vialer/data/repositories/voicemail/voicemail_account_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

const _voicemail = VoicemailAccount(id: '1', name: 'Sales', description: null);

void main() {
  group('RefreshClientAvailableOutgoingNumbers', () {
    test('replaces the outgoing numbers of the client', () async {
      final user = TestFactory.user(
        client: TestFactory.client(
          outgoingNumbers: [TestFactory.outgoingNumber()],
        ),
      );
      final numbers = [TestFactory.outgoingNumber()];
      final repository = MockOutgoingNumbersRepository();
      registerMock<OutgoingNumbersRepository>(repository);
      when(
        repository.getOutgoingNumbersAvailableToClient(user.client),
      ).thenAnswer((_) async => numbers);

      final mutator = await const RefreshClientAvailableOutgoingNumbers()(user);

      expect(mutator(user).client.outgoingNumbers, numbers);
    });
  });

  group('RefreshClientVoicemailAccounts', () {
    late MockVoicemailAccountsRepository repository;

    setUp(() {
      repository = MockVoicemailAccountsRepository();
      registerMock<VoicemailAccountsRepository>(repository);
      when(
        repository.getVoicemailAccounts(any),
      ).thenAnswer((_) async => [_voicemail]);
    });

    test('replaces the voicemail accounts when permitted', () async {
      final user = TestFactory.user(
        permissions: {Permission.canViewVoicemailAccounts},
      );

      final mutator = await const RefreshClientVoicemailAccounts()(user);

      expect(mutator(user).client.voicemailAccounts, [_voicemail]);
    });

    test('does nothing without permission', () async {
      final user = TestFactory.user();

      final mutator = await const RefreshClientVoicemailAccounts()(user);

      expect(mutator(user), user);
      verifyNever(repository.getVoicemailAccounts(any));
    });
  });

  group('RefreshClientTemporaryRedirect', () {
    final redirect = TemporaryRedirect(
      endsAt: DateTime.utc(2026, 12, 24),
      destination: const TemporaryRedirectDestination.voicemail(_voicemail),
    );
    late MockBusinessAvailabilityRepository repository;

    setUp(() async {
      repository = MockBusinessAvailabilityRepository();
      registerMock<BusinessAvailabilityRepository>(repository);
      when(
        repository.getCurrentTemporaryRedirect(user: anyNamed('user')),
      ).thenAnswer((_) async => redirect);
    });

    test('stores the current redirect and broadcasts it', () async {
      final user = TestFactory.user(
        permissions: {Permission.canChangeTemporaryRedirect},
      );
      await registerInMemoryStorage(user: user);
      final events = <TemporaryRedirectDidChangeEvent>[];
      registerEventBus().stream.on<TemporaryRedirectDidChangeEvent>(
        events.add,
      );

      final mutator = await const RefreshClientTemporaryRedirect()(user);
      await pumpEventQueue();

      expect(mutator(user).client.currentTemporaryRedirect, redirect);
      expect(events.single.current, redirect);
    });

    test('does nothing without permission', () async {
      final user = TestFactory.user();

      final mutator = await const RefreshClientTemporaryRedirect()(user);

      expect(mutator(user), user);
      verifyNever(
        repository.getCurrentTemporaryRedirect(user: anyNamed('user')),
      );
    });
  });

  group('RefreshClientOpeningHoursModules', () {
    const module = OpeningHoursModule(id: 'oh', name: 'Office');
    late MockOpeningHoursRepository repository;

    setUp(() {
      repository = MockOpeningHoursRepository();
      registerMock<OpeningHoursRepository>(repository);
      when(
        repository.getModules(user: anyNamed('user')),
      ).thenAnswer((_) async => [module]);
    });

    test('replaces the opening hours modules when permitted', () async {
      final user = TestFactory.user(
        permissions: {Permission.canChangeOpeningHours},
      );
      await registerInMemoryStorage(user: user);

      final mutator = await const RefreshClientOpeningHoursModules()(user);

      expect(mutator(user).client.openingHoursModules, [module]);
    });

    test('does nothing without permission', () async {
      final user = TestFactory.user();

      final mutator = await const RefreshClientOpeningHoursModules()(user);

      expect(mutator(user), user);
      verifyNever(repository.getModules(user: anyNamed('user')));
    });
  });

  group('RefreshClientVoipConfig', () {
    late MockClientVoipConfigRepository repository;
    late MockMetricsRepository metrics;

    setUp(() {
      repository = MockClientVoipConfigRepository();
      metrics = MockMetricsRepository();
      registerMock<ClientVoipConfigRepository>(repository);
      registerMock<MetricsRepository>(metrics);
    });

    Future<User> refresh(User user, ClientVoipConfig latest) async {
      when(repository.get()).thenAnswer((_) async => latest);
      final mutator = await const RefreshClientVoipConfig()(user);
      return mutator(user);
    }

    test('stores the latest config', () async {
      final latest = TestFactory.clientVoipConfig();

      final user = await refresh(TestFactory.user(), latest);

      expect(user.client.voip, latest);
    });

    test('tracks a change from one client config to another', () async {
      final current = TestFactory.clientVoipConfig();
      final latest = TestFactory.clientVoipConfig();

      await refresh(
        TestFactory.user(client: TestFactory.client(voip: current)),
        latest,
      );

      verify(
        metrics.track('server-config-changed', {
          'from': current.toString(),
          'to': latest.toString(),
        }),
      ).called(1);
    });

    test('does not track an unchanged config', () async {
      final current = TestFactory.clientVoipConfig();

      await refresh(
        TestFactory.user(client: TestFactory.client(voip: current)),
        current,
      );

      verifyNever(metrics.track(any, any));
    });

    test('does not track the first config replacing the fallback', () async {
      await refresh(
        TestFactory.user(
          client: TestFactory.client(voip: ClientVoipConfig.fallback()),
        ),
        TestFactory.clientVoipConfig(),
      );

      verifyNever(metrics.track(any, any));
    });
  });
}
