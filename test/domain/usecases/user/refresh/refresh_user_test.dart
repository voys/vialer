import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/authentication/user_logged_in.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/onboarding/login_credentials.dart';
import 'package:vialer/data/models/user/events/logged_in_user_was_refreshed.dart';
import 'package:vialer/data/models/user/refresh/user_refresh_task.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/voicemail/voicemail_account_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/domain/usecases/user/refresh/refresh_user.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'user_refresh_repositories.dart';

void main() {
  late StorageRepository storage;
  late MockAuthRepository auth;
  late List<EventBusEvent> events;

  const credentials = LoginCredentials.userProvided(
    email: 'user@example.com',
    password: 'secret1!',
  );

  setUp(() async {
    storage = await registerInMemoryStorage();
    auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);
    events = [];
    registerEventBus().stream.listen(events.add);
    registerUserRefreshRepositories();
  });

  MockOutgoingNumbersRepository registerOutgoingNumbers() {
    final repository = MockOutgoingNumbersRepository();
    registerMock<OutgoingNumbersRepository>(repository);
    when(
      repository.getOutgoingNumbersAvailableToClient(any),
    ).thenAnswer((_) async => []);
    return repository;
  }

  group('when no user is stored', () {
    test('fetches the user with the credentials and stores it', () async {
      final user = TestFactory.user();
      when(
        auth.getUserFromCredentials(credentials),
      ).thenAnswer((_) async => user);

      final result = await RefreshUser()(
        tasksToPerform: [],
        credentials: credentials,
      );

      expect(result!.uuid, user.uuid);
      expect(storage.user!.uuid, user.uuid);
    });

    test('broadcasts that the user logged in', () async {
      when(
        auth.getUserFromCredentials(any),
      ).thenAnswer((_) async => TestFactory.user());

      final result = await RefreshUser()(
        tasksToPerform: [],
        credentials: credentials,
      );
      await pumpEventQueue();

      expect(events, [UserLoggedIn(user: result!)]);
    });

    test('fetches permissions before running the other tasks', () async {
      final voicemailAccount = TestFactory.voicemailAccount();
      registerUserRefreshRepositories(
        grantedPermissions: [VoipgridPermission.viewVoicemail],
      );
      final voicemail = MockVoicemailAccountsRepository();
      registerMock<VoicemailAccountsRepository>(voicemail);
      when(
        voicemail.getVoicemailAccounts(any),
      ).thenAnswer((_) async => [voicemailAccount]);
      when(
        auth.getUserFromCredentials(any),
      ).thenAnswer((_) async => TestFactory.user());

      final result = await RefreshUser()(
        tasksToPerform: [UserRefreshTask.clientVoicemailAccounts],
        credentials: credentials,
      );

      expect(result!.permissions, {Permission.canViewVoicemailAccounts});
      expect(result.client.voicemailAccounts, [voicemailAccount]);
    });

    test('skips tasks the fetched permissions do not allow', () async {
      final voicemail = MockVoicemailAccountsRepository();
      registerMock<VoicemailAccountsRepository>(voicemail);
      when(
        auth.getUserFromCredentials(any),
      ).thenAnswer((_) async => TestFactory.user());

      final result = await RefreshUser()(
        tasksToPerform: [UserRefreshTask.clientVoicemailAccounts],
        credentials: credentials,
      );

      expect(result!.permissions, isEmpty);
      verifyNever(voicemail.getVoicemailAccounts(any));
    });

    test('stores the user before fetching permissions', () async {
      final user = TestFactory.user();
      User? storedWhileFetchingPermissions;
      final permissions = MockUserPermissionsRepository();
      registerMock<UserPermissionsRepository>(permissions);
      when(
        permissions.getGrantedPermissions(user: anyNamed('user')),
      ).thenAnswer(
        (_) async {
          storedWhileFetchingPermissions = storage.user;
          return [];
        },
      );
      when(auth.getUserFromCredentials(any)).thenAnswer((_) async => user);

      await RefreshUser()(tasksToPerform: [], credentials: credentials);

      expect(storedWhileFetchingPermissions?.uuid, user.uuid);
    });

    test('returns null and stores nothing without a user', () async {
      final result = await RefreshUser()(
        tasksToPerform: UserRefreshTask.all,
        credentials: credentials,
      );
      await pumpEventQueue();

      expect(result, isNull);
      expect(storage.user, isNull);
      expect(events, isEmpty);
    });
  });

  group('when a user is stored', () {
    late User storedUser;

    setUp(() {
      storedUser = TestFactory.user(
        appAccount: TestFactory.appAccount(),
        webphoneAccountId: '1234',
        permissions: {Permission.canViewVoicemailAccounts},
        client: TestFactory.client(
          outgoingNumbers: [TestFactory.outgoingNumber()],
        ),
      );
      storage.user = storedUser;
    });

    test('does not fetch the user without the userCore task', () async {
      await RefreshUser()(tasksToPerform: [UserRefreshTask.userDetails]);

      verifyNever(auth.getUserFromCredentials(any));
    });

    test('keeps locally refreshed data when updating the core', () async {
      final latest = TestFactory.user(
        uuid: storedUser.uuid,
        email: 'new@example.com',
        firstName: 'New',
        token: 'new-token',
      );
      when(auth.getUserFromCredentials(null)).thenAnswer((_) async => latest);

      final result = await RefreshUser()(
        tasksToPerform: [UserRefreshTask.userCore],
      );

      expect(result!.email, 'new@example.com');
      expect(result.firstName, 'New');
      expect(result.token, 'new-token');
      expect(result.permissions, storedUser.permissions);
      expect(result.client, storedUser.client);
      expect(result.appAccount, storedUser.appAccount);
      expect(result.webphoneAccountId, '1234');
      expect(storage.user!.email, 'new@example.com');
    });

    test('returns the stored user when the server has no user', () async {
      final result = await RefreshUser()(
        tasksToPerform: [UserRefreshTask.userCore],
      );
      await pumpEventQueue();

      expect(jsonEncode(result), jsonEncode(storedUser));
      expect(events, isEmpty);
    });

    test('broadcasts the refreshed user with the tasks performed', () async {
      final number = TestFactory.outgoingNumber();
      final outgoingNumbers = registerOutgoingNumbers();
      when(
        outgoingNumbers.getOutgoingNumbersAvailableToClient(any),
      ).thenAnswer((_) async => [number]);

      final result = await RefreshUser()(
        tasksToPerform: [UserRefreshTask.clientOutgoingNumbers],
      );
      await pumpEventQueue();

      final event = events.single as LoggedInUserWasRefreshed;
      expect(event.current, result);
      expect(
        event.previous.client.outgoingNumbers,
        storedUser.client.outgoingNumbers,
      );
      expect(event.current.client.outgoingNumbers, [number]);
      expect(event.tasksPerformed, [UserRefreshTask.clientOutgoingNumbers]);
      expect(event.isFirstTime, isFalse);
    });

    test('applies and stores the result of every task', () async {
      final number = TestFactory.outgoingNumber();
      final voicemailAccount = TestFactory.voicemailAccount();
      final outgoingNumbers = registerOutgoingNumbers();
      when(
        outgoingNumbers.getOutgoingNumbersAvailableToClient(any),
      ).thenAnswer((_) async => [number]);
      final voicemail = MockVoicemailAccountsRepository();
      registerMock<VoicemailAccountsRepository>(voicemail);
      when(
        voicemail.getVoicemailAccounts(any),
      ).thenAnswer((_) async => [voicemailAccount]);

      final result = await RefreshUser()(
        tasksToPerform: [
          UserRefreshTask.clientOutgoingNumbers,
          UserRefreshTask.clientVoicemailAccounts,
          UserRefreshTask.voipgridUserPermissions,
        ],
      );

      expect(result!.client.outgoingNumbers, [number]);
      expect(result.client.voicemailAccounts, [voicemailAccount]);
      expect(result.permissions, isEmpty);
      expect(jsonEncode(storage.user), jsonEncode(result));
    });

    test('stores nothing when one of the tasks fails', () async {
      final outgoingNumbers = registerOutgoingNumbers();
      when(
        outgoingNumbers.getOutgoingNumbersAvailableToClient(any),
      ).thenThrow(Exception('offline'));

      await expectLater(
        RefreshUser()(tasksToPerform: [UserRefreshTask.clientOutgoingNumbers]),
        throwsException,
      );
      await pumpEventQueue();

      expect(jsonEncode(storage.user), jsonEncode(storedUser));
      expect(events, isEmpty);
    });

    group('synchronized', () {
      test('shares a running refresh instead of starting another', () async {
        final completer = Completer<User?>();
        when(
          auth.getUserFromCredentials(any),
        ).thenAnswer((_) => completer.future);

        final first = RefreshUser()(tasksToPerform: [UserRefreshTask.userCore]);
        final second = RefreshUser()(
          tasksToPerform: [UserRefreshTask.userCore],
        );
        completer.complete(storedUser);

        expect(await first, await second);
        verify(auth.getUserFromCredentials(any)).called(1);
      });

      test('runs every refresh when not synchronized', () async {
        when(
          auth.getUserFromCredentials(any),
        ).thenAnswer((_) async => storedUser);

        await Future.wait([
          RefreshUser()(
            tasksToPerform: [UserRefreshTask.userCore],
            synchronized: false,
          ),
          RefreshUser()(
            tasksToPerform: [UserRefreshTask.userCore],
            synchronized: false,
          ),
        ]);

        verify(auth.getUserFromCredentials(any)).called(2);
      });
    });
  });
}
