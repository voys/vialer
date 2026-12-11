import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/colltacts/colltact.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/events/colleague_list_did_change.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/authentication/user_was_logged_out.dart';
import 'package:vialer/presentation/features/colltacts/controllers/colleagues/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../feature_test_utils.dart';

void main() {
  late EventBus eventBus;
  late MockResgate resgate;
  late FakeCallerCubit caller;

  Future<void> setUpWith({Permissions permissions = const {}}) async {
    eventBus = await registerFeatureDependencies(
      user: TestFactory.user(permissions: permissions),
    );
    resgate = dependencyLocator<Resgate>() as MockResgate;
    caller = FakeCallerCubit();
  }

  ColleaguesCubit createCubit() {
    final cubit = ColleaguesCubit(caller);
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> broadcastColleagues(List<Colleague> colleagues) async {
    eventBus.broadcast(ColleagueListDidChangeEvent(colleagues));
    await pumpEventQueue();
  }

  setUp(setUpWith);

  test('starts out loading', () {
    expect(
      createCubit().state,
      const ColleaguesState.loading(showOnlineColleaguesOnly: false),
    );
  });

  group('when the colleague list changes', () {
    test('shows the new colleagues', () async {
      final cubit = createCubit();
      final colleagues = [TestFactory.colleague(), TestFactory.colleague()];

      await broadcastColleagues(colleagues);

      expect(cubit.state, isA<ColleaguesLoaded>());
      expect((cubit.state as ColleaguesLoaded).colleagues, colleagues);
    });

    test('applies the stored online only setting', () async {
      final cubit = createCubit();
      await dependencyLocator<SettingsRepository>().change(
        AppSetting.showOnlineColleaguesOnly,
        false,
      );

      await broadcastColleagues([TestFactory.colleague()]);

      expect(cubit.state.showOnlineColleaguesOnly, isFalse);
    });

    test('shows online colleagues only by default', () async {
      final cubit = createCubit();

      await broadcastColleagues([TestFactory.colleague()]);

      expect(cubit.state.showOnlineColleaguesOnly, isTrue);
    });

    test('is up to date while the websocket is connected', () async {
      when(resgate.isConnected).thenReturn(true);
      final cubit = createCubit();

      await broadcastColleagues([TestFactory.colleague()]);

      expect((cubit.state as ColleaguesLoaded).upToDate, isTrue);
    });

    test('is not up to date while the websocket is disconnected', () async {
      when(resgate.isConnected).thenReturn(false);
      final cubit = createCubit();

      await broadcastColleagues([TestFactory.colleague()]);

      expect((cubit.state as ColleaguesLoaded).upToDate, isFalse);
    });

    test('emits again when the same list instance changes', () async {
      final cubit = createCubit();
      final colleagues = [TestFactory.colleague()];
      await broadcastColleagues(colleagues);
      final states = <ColleaguesState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      colleagues.add(TestFactory.colleague());
      await broadcastColleagues(colleagues);

      expect(states, hasLength(1));
      expect((cubit.state as ColleaguesLoaded).colleagues, hasLength(2));
    });
  });

  test('goes back to loading when the user logs out', () async {
    final cubit = createCubit();
    await broadcastColleagues([TestFactory.colleague()]);
    cubit.showOnlineColleaguesOnly = false;

    eventBus.broadcast(const UserWasLoggedOutEvent());
    await pumpEventQueue();

    expect(
      cubit.state,
      const ColleaguesState.loading(showOnlineColleaguesOnly: false),
    );
  });

  group('showOnlineColleaguesOnly', () {
    test('reads the stored setting', () async {
      final cubit = createCubit();
      await dependencyLocator<SettingsRepository>().change(
        AppSetting.showOnlineColleaguesOnly,
        false,
      );

      expect(cubit.showOnlineColleaguesOnly, isFalse);
    });

    test('updates the state and stores the setting', () async {
      final cubit = createCubit();
      await broadcastColleagues([TestFactory.colleague()]);

      cubit.showOnlineColleaguesOnly = false;
      await pumpEventQueue();

      expect(cubit.state.showOnlineColleaguesOnly, isFalse);
      expect(cubit.showOnlineColleaguesOnly, isFalse);
    });

    test('keeps the colleagues when changed', () async {
      final cubit = createCubit();
      final colleagues = [TestFactory.colleague()];
      await broadcastColleagues(colleagues);

      cubit.showOnlineColleaguesOnly = false;

      expect((cubit.state as ColleaguesLoaded).colleagues, colleagues);
    });
  });

  group('shouldShowColleagues', () {
    test('is false without the permission to view colleagues', () async {
      final cubit = createCubit();
      await broadcastColleagues([TestFactory.colleague()]);

      expect(cubit.shouldShowColleagues, isFalse);
      expect(cubit.canViewColleagues, isFalse);
    });

    test('is true while loading with the permission', () async {
      await setUpWith(permissions: {Permission.canViewColleagues});

      final cubit = createCubit();

      expect(cubit.shouldShowColleagues, isTrue);
      expect(cubit.canViewColleagues, isTrue);
    });

    test('is true when there are colleagues', () async {
      await setUpWith(permissions: {Permission.canViewColleagues});
      final cubit = createCubit();

      await broadcastColleagues([TestFactory.colleague()]);

      expect(cubit.shouldShowColleagues, isTrue);
    });

    test('is false when there are no colleagues', () async {
      await setUpWith(permissions: {Permission.canViewColleagues});
      final cubit = createCubit();

      await broadcastColleagues([]);

      expect(cubit.shouldShowColleagues, isFalse);
    });
  });

  test('refresh refreshes the websocket', () async {
    await createCubit().refresh();

    verify(resgate.refresh()).called(1);
  });

  test('call places the call with colleagues as the origin', () async {
    await createCubit().call('201');

    expect(caller.calls, [('201', CallOrigin.colleagues)]);
  });

  group('refreshColltactColleague', () {
    test('returns the latest version of the colleague', () async {
      final cubit = createCubit();
      final old = TestFactory.colleague(
        id: 'colleague-1',
        status: ColleagueAvailabilityStatus.offline,
      );
      final latest = old.copyWith(status: ColleagueAvailabilityStatus.busy);
      await broadcastColleagues([TestFactory.colleague(), latest]);

      expect(
        cubit.refreshColltactColleague(Colltact.colleague(old)),
        Colltact.colleague(latest),
      );
    });

    test('returns the colleague as is when it no longer exists', () async {
      final cubit = createCubit();
      await broadcastColleagues([TestFactory.colleague()]);
      final colltact = Colltact.colleague(TestFactory.colleague());

      expect(cubit.refreshColltactColleague(colltact), colltact);
    });

    test('returns the colleague as is while loading', () {
      final colltact = Colltact.colleague(TestFactory.colleague());

      expect(createCubit().refreshColltactColleague(colltact), colltact);
    });

    test('returns other kinds of colltacts as is', () async {
      final cubit = createCubit();
      await broadcastColleagues([TestFactory.colleague()]);
      final colltact = Colltact.contact(TestFactory.contact());

      expect(cubit.refreshColltactColleague(colltact), colltact);
    });
  });

  group('filteredColleagues', () {
    final online = [
      for (final status in [
        ColleagueAvailabilityStatus.available,
        ColleagueAvailabilityStatus.availableForColleagues,
        ColleagueAvailabilityStatus.doNotDisturb,
        ColleagueAvailabilityStatus.busy,
      ])
        TestFactory.colleague(status: status),
      TestFactory.colleague(
        status: ColleagueAvailabilityStatus.unknown,
        destination: const ColleagueDestination(
          number: '+31201234567',
          type: ColleagueDestinationType.fixed,
        ),
      ),
    ];
    final offline = [
      TestFactory.colleague(status: ColleagueAvailabilityStatus.offline),
      TestFactory.colleague(status: null),
      TestFactory.colleague(
        status: ColleagueAvailabilityStatus.unknown,
        destination: const ColleagueDestination(
          number: '201',
          type: ColleagueDestinationType.voipAccount,
        ),
      ),
      TestFactory.unconnectedVoipAccount(),
    ];

    test('contains only online colleagues when filtering', () {
      final state = ColleaguesLoaded(
        [...offline, ...online],
        showOnlineColleaguesOnly: true,
      );

      expect(state.filteredColleagues, online);
    });

    test('contains every colleague when not filtering', () {
      final state = ColleaguesLoaded(
        [...offline, ...online],
        showOnlineColleaguesOnly: false,
      );

      expect(state.filteredColleagues, [...offline, ...online]);
    });
  });
}
