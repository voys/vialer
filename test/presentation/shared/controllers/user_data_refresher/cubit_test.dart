import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/events/logged_in_user_was_refreshed.dart';
import 'package:vialer/data/models/user/refresh/user_refresh_task.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/domain/usecases/authentication/user_was_logged_out.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';
import 'package:vialer/presentation/shared/controllers/user_data_refresher/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late User user;
  late StorageRepository storage;
  late EventBus eventBus;
  late MockAuthRepository auth;
  late MockVoipRepository voip;
  late MockRegisterToMiddlewareUseCase registerToMiddleware;

  setUp(() async {
    user = TestFactory.user();
    storage = await registerInMemoryStorage(
      user: user,
      values: {'has_completed_onboarding': true},
    );
    eventBus = registerEventBus();
    auth = MockAuthRepository();
    voip = MockVoipRepository();
    registerToMiddleware = MockRegisterToMiddlewareUseCase();
    registerMock<AuthRepository>(auth);
    registerMock<VoipRepository>(voip);
    registerMock<RegisterToMiddlewareUseCase>(registerToMiddleware);

    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => user.copyWith(firstName: 'Refreshed'));
  });

  test('starts out not refreshing', () async {
    final cubit = UserDataRefresherCubit();

    expect(cubit.state, const NotRefreshing());

    await cubit.close();
  });

  test('does nothing when the user is not onboarded', () async {
    storage.hasCompletedOnboarding = false;
    final cubit = UserDataRefresherCubit();
    final states = <UserDataRefresherState>[];
    final subscription = cubit.stream.listen(states.add);

    await cubit.refreshIfReady([UserRefreshTask.userCore]);
    await pumpEventQueue();

    expect(states, isEmpty);
    verifyNever(auth.getUserFromCredentials(any));
    verifyNever(registerToMiddleware());

    await subscription.cancel();
    await cubit.close();
  });

  test('is refreshing while the user is refreshed', () async {
    final cubit = UserDataRefresherCubit();
    final states = <UserDataRefresherState>[];
    final subscription = cubit.stream.listen(states.add);

    await cubit.refreshIfReady([UserRefreshTask.userCore]);
    await pumpEventQueue();

    expect(states, const [Refreshing(), NotRefreshing()]);

    await subscription.cancel();
    await cubit.close();
  });

  test('stores the refreshed user and registers to the middleware', () async {
    final cubit = UserDataRefresherCubit();
    final refreshed = eventBus.stream
        .where((event) => event is LoggedInUserWasRefreshed)
        .first;

    await cubit.refreshIfReady([UserRefreshTask.userCore]);

    expect(storage.user!.firstName, 'Refreshed');
    expect(await refreshed, isA<LoggedInUserWasRefreshed>());
    verify(registerToMiddleware()).called(1);

    await cubit.close();
  });

  test('does not refresh the same task again within a minute', () async {
    final cubit = UserDataRefresherCubit();

    await cubit.refreshIfReady([UserRefreshTask.userCore]);
    await cubit.refreshIfReady([UserRefreshTask.userCore]);

    verify(auth.getUserFromCredentials(any)).called(1);
    verify(registerToMiddleware()).called(1);
    expect(cubit.state, const NotRefreshing());

    await cubit.close();
  });

  test('does not refresh when no tasks are given', () async {
    final cubit = UserDataRefresherCubit();

    await cubit.refreshIfReady([]);

    verifyNever(auth.getUserFromCredentials(any));
    verifyNever(registerToMiddleware());
    expect(cubit.state, const NotRefreshing());

    await cubit.close();
  });

  test('tracks the refresh interval per cubit', () async {
    final first = UserDataRefresherCubit();
    final second = UserDataRefresherCubit();

    await first.refreshIfReady([UserRefreshTask.userCore]);
    await second.refreshIfReady([UserRefreshTask.userCore]);

    verify(auth.getUserFromCredentials(any)).called(2);

    await first.close();
    await second.close();
  });

  group('when logged in somewhere else', () {
    setUp(() => storage.isLoggedInSomewhereElse = true);

    test('logs out instead of refreshing', () async {
      final cubit = UserDataRefresherCubit();
      final loggedOut = eventBus.stream
          .where((event) => event is UserWasLoggedOutEvent)
          .first;

      await cubit.refreshIfReady([UserRefreshTask.userCore]);

      expect(await loggedOut, isA<UserWasLoggedOutEvent>());
      verify(voip.close()).called(1);
      verifyNever(auth.getUserFromCredentials(any));
      verifyNever(registerToMiddleware());
      expect(storage.user, isNull);
      expect(cubit.state, const NotRefreshing());

      await cubit.close();
    });
  });
}
