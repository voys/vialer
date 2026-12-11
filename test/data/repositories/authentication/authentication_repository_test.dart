import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/onboarding/auto_login.dart';
import 'package:vialer/data/models/onboarding/exceptions.dart';
import 'package:vialer/data/models/onboarding/login_credentials.dart';
import 'package:vialer/data/models/onboarding/two_factor_authentication_required.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import '../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late AuthRepository repository;

  const email = 'user@example.com';
  const password = 'secret';
  const token = 'api-token';

  Map<String, dynamic> systemUserJson({
    String? mobileNumber = TestFactory.mobileNumber,
    String? outgoingCli,
    String? appAccount = 'https://example.com/api/appaccount/123/',
  }) => {
    'uuid': 'user-uuid',
    'email': email,
    'mobile_nr': mobileNumber,
    'first_name': 'Jane',
    'preposition': 'van',
    'last_name': 'Dijk',
    'app_account': appAccount,
    'outgoing_cli': outgoingCli,
    'client_id': 42,
    'client_uuid': 'client-uuid',
    'client_name': 'Voys',
    'client': 'https://example.com/api/client/42/',
  };

  void stubSystemUser(Map<String, dynamic> json) => when(
    service.getSystemUser(authorization: anyNamed('authorization')),
  ).thenAnswer((_) async => successResponse(json));

  void stubToken(Map<String, dynamic> body) => when(
    service.getToken(any),
  ).thenAnswer((_) async => successResponse(body));

  setUp(() async {
    provideDummyResponses();
    await registerInMemoryStorage();
    service = MockVoipgridService();
    repository = AuthRepository(service);
  });

  group('getUserFromCredentials with user provided credentials', () {
    const credentials = LoginCredentials.userProvided(
      email: email,
      password: password,
    );

    test('returns the user with the token from the api', () async {
      stubToken({'api_token': token});
      stubSystemUser(systemUserJson());

      final user = (await repository.getUserFromCredentials(credentials))!;

      expect(user.uuid, 'user-uuid');
      expect(user.email, email);
      expect(user.fullName, 'Jane van Dijk');
      expect(user.token, token);
      expect(user.appAccountId, '123');
      expect(user.client.id, 42);
      expect(user.client.uuid, 'client-uuid');
      expect(user.client.name, 'Voys');
      expect(user.client.url, Uri.parse('https://example.com/api/client/42/'));
    });

    test('requests a token with the email and password', () async {
      stubToken({'api_token': token});
      stubSystemUser(systemUserJson());

      await repository.getUserFromCredentials(credentials);

      verify(service.getToken({'email': email, 'password': password}));
    });

    test('fetches the user with legacy token authorization', () async {
      stubToken({'api_token': token});
      stubSystemUser(systemUserJson());

      await repository.getUserFromCredentials(credentials);

      verify(service.getSystemUser(authorization: 'Token $email:$token'));
    });

    test('sends the two factor code when provided', () async {
      stubToken({'api_token': token});
      stubSystemUser(systemUserJson());

      await repository.getUserFromCredentials(
        const LoginCredentials.userProvided(
          email: email,
          password: password,
          twoFactorCode: '123456',
        ),
      );

      verify(
        service.getToken({
          'email': email,
          'password': password,
          'two_factor_token': '123456',
        }),
      );
    });

    test('throws when a two factor code is required', () async {
      when(service.getToken(any)).thenAnswer(
        (_) async => errorResponse(
          400,
          error: '{"two_factor_token": ["This field is required"]}',
        ),
      );

      expect(
        repository.getUserFromCredentials(credentials),
        throwsA(isA<TwoFactorAuthenticationRequiredException>()),
      );
    });

    test('returns null for a wrong two factor code', () async {
      when(service.getToken(any)).thenAnswer(
        (_) async => errorResponse(
          400,
          error: '{"two_factor_token": ["Invalid code"]}',
        ),
      );

      final user = await repository.getUserFromCredentials(
        const LoginCredentials.userProvided(
          email: email,
          password: password,
          twoFactorCode: '000000',
        ),
      );

      expect(user, isNull);
    });

    test('returns null for wrong credentials', () async {
      when(service.getToken(any)).thenAnswer(
        (_) async => errorResponse(400, error: '{"non_field_errors": []}'),
      );

      expect(await repository.getUserFromCredentials(credentials), isNull);
      verifyNever(
        service.getSystemUser(authorization: anyNamed('authorization')),
      );
    });

    test('returns null when the token response has no token', () async {
      stubToken({});

      expect(await repository.getUserFromCredentials(credentials), isNull);
    });

    test('throws when the password must be changed', () async {
      stubToken({'api_token': token});
      when(
        service.getSystemUser(authorization: anyNamed('authorization')),
      ).thenAnswer(
        (_) async => errorResponse(
          403,
          error: 'You need to change your password in the portal',
        ),
      );

      expect(
        repository.getUserFromCredentials(credentials),
        throwsA(isA<NeedToChangePasswordException>()),
      );
    });

    test('throws when the user cannot be retrieved', () async {
      stubToken({'api_token': token});
      when(
        service.getSystemUser(authorization: anyNamed('authorization')),
      ).thenAnswer((_) async => errorResponse(500));

      expect(
        repository.getUserFromCredentials(credentials),
        throwsA(isA<FailedToRetrieveUserException>()),
      );
    });

    test('throws when the user json is malformed', () async {
      stubToken({'api_token': token});
      stubSystemUser({'uuid': 'only-a-uuid'});

      expect(
        repository.getUserFromCredentials(credentials),
        throwsA(isA<FailedToRetrieveUserException>()),
      );
    });
  });

  group('getUserFromCredentials stores settings from the user', () {
    SettingsRepository settings() => dependencyLocator<SettingsRepository>();

    test('stores the mobile and outgoing number', () async {
      stubSystemUser(
        systemUserJson(outgoingCli: '+31201234567'),
      );

      await repository.getUserFromCredentials(null);

      expect(
        settings().get(CallSetting.mobileNumber),
        TestFactory.mobileNumber,
      );
      expect(
        settings().get(CallSetting.outgoingNumber),
        const OutgoingNumber.unsuppressed('+31201234567'),
      );
    });

    test('stores a suppressed outgoing number', () async {
      stubSystemUser(systemUserJson(outgoingCli: 'suppressed'));

      await repository.getUserFromCredentials(null);

      expect(
        settings().get(CallSetting.outgoingNumber),
        const OutgoingNumber.suppressed(),
      );
    });

    test('stores an empty mobile number when there is none', () async {
      stubSystemUser(systemUserJson(mobileNumber: null));

      await repository.getUserFromCredentials(null);

      expect(settings().get(CallSetting.mobileNumber), '');
    });
  });

  group('getUserFromCredentials with stored credentials', () {
    test('fetches the user without an explicit authorization', () async {
      stubSystemUser(systemUserJson(appAccount: null));

      final user = (await repository.getUserFromCredentials(null))!;

      expect(user.uuid, 'user-uuid');
      expect(user.appAccountUrl, isNull);
      verify(service.getSystemUser());
      verifyNever(service.getToken(any));
    });
  });

  test('imported legacy credentials fetch the user with that token', () async {
    stubSystemUser(systemUserJson());

    await repository.getUserFromCredentials(
      const LoginCredentials.importedFromLegacyApp(token, email),
    );

    verify(service.getSystemUser(authorization: 'Token $email:$token'));
  });

  group('changePassword', () {
    test('changes the password and authenticates again', () async {
      when(
        service.password(any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));
      stubToken({'api_token': token});
      stubSystemUser(systemUserJson());

      final changed = await repository.changePassword(
        email: email,
        currentPassword: password,
        newPassword: 'new-secret',
      );

      expect(changed, isTrue);
      verify(
        service.password({
          'email_address': email,
          'current_password': password,
          'new_password': 'new-secret',
        }),
      );
      verify(service.getToken({'email': email, 'password': 'new-secret'}));
    });

    test('returns false when changing fails', () async {
      when(
        service.password(any),
      ).thenAnswer((_) async => errorResponse(400));

      final changed = await repository.changePassword(
        email: email,
        currentPassword: password,
        newPassword: 'new-secret',
      );

      expect(changed, isFalse);
      verifyNever(service.getToken(any));
    });
  });

  group('requestNewPassword', () {
    test('returns true when the request succeeds', () async {
      when(
        service.requestNewPassword(any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      expect(await repository.requestNewPassword(email: email), isTrue);
      verify(service.requestNewPassword({'email': email}));
    });

    test('returns false when the request fails', () async {
      when(
        service.requestNewPassword(any),
      ).thenAnswer((_) async => errorResponse(400));

      expect(await repository.requestNewPassword(email: email), isFalse);
    });
  });

  group('getAutoLoginToken', () {
    test('returns the token', () async {
      when(
        service.getAutoLoginToken(),
      ).thenAnswer((_) async => successResponse({'token': 'auto-login'}));

      expect(await repository.getAutoLoginToken(), 'auto-login');
    });

    test('throws when the request fails', () async {
      when(
        service.getAutoLoginToken(),
      ).thenAnswer((_) async => errorResponse(401));

      expect(
        repository.getAutoLoginToken(),
        throwsA(isA<AutoLoginException>()),
      );
    });
  });

  group('changeMobileNumber', () {
    test('returns true when the change succeeds', () async {
      when(
        service.changeMobileNumber(any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      expect(
        await repository.changeMobileNumber(TestFactory.mobileNumber),
        isTrue,
      );
      verify(
        service.changeMobileNumber({'mobile_nr': TestFactory.mobileNumber}),
      );
    });

    testWidgets('retries and succeeds on a later attempt', (tester) async {
      var attempts = 0;
      when(service.changeMobileNumber(any)).thenAnswer(
        (_) async => ++attempts < 3
            ? errorResponse(500)
            : successResponse(<String, dynamic>{}),
      );

      bool? result;
      repository
          .changeMobileNumber(TestFactory.mobileNumber)
          .then((r) => result = r);
      await tester.pump(const Duration(seconds: 5));

      expect(result, isTrue);
      expect(attempts, 3);
    });

    testWidgets('returns false after every attempt fails', (tester) async {
      when(
        service.changeMobileNumber(any),
      ).thenAnswer((_) async => errorResponse(500));

      bool? result;
      repository
          .changeMobileNumber(TestFactory.mobileNumber)
          .then((r) => result = r);
      await tester.pump(const Duration(seconds: 5));

      expect(result, isFalse);
      verify(service.changeMobileNumber(any)).called(4);
    });
  });

  group('updateAppAccount', () {
    test('sends both flags and returns true on success', () async {
      when(
        service.updateMobileProfile(any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      final updated = await repository.updateAppAccount(
        useOpus: true,
        useEncryption: false,
      );

      expect(updated, isTrue);
      verify(
        service.updateMobileProfile({
          'appaccount_use_opus': true,
          'appaccount_use_encryption': false,
        }),
      );
    });

    test('returns false on failure', () async {
      when(
        service.updateMobileProfile(any),
      ).thenAnswer((_) async => errorResponse(500));

      expect(
        await repository.updateAppAccount(useOpus: false, useEncryption: true),
        isFalse,
      );
    });
  });

  group('mobile number fallback', () {
    final user = TestFactory.user(
      uuid: 'user-uuid',
      client: TestFactory.client(id: 42),
    );

    Map<String, dynamic> settingsJson({bool fallback = true}) => {
      'app': {
        'mobile_number': TestFactory.mobileNumber,
        'use_mobile_number_as_fallback': fallback,
        'voip_account': {'id': 'voip-id', 'description': 'App'},
      },
    };

    void stubSettings(Map<String, dynamic> json) => when(
      service.getUserSettings(clientId: '42', userId: 'user-uuid'),
    ).thenAnswer((_) async => successResponse(json));

    group('isUserUsingMobileNumberAsFallback', () {
      for (final fallback in [true, false]) {
        test('returns $fallback from the user settings', () async {
          stubSettings(settingsJson(fallback: fallback));

          expect(
            await repository.isUserUsingMobileNumberAsFallback(user),
            fallback,
          );
        });
      }

      test('returns false when the request fails', () async {
        when(
          service.getUserSettings(
            clientId: anyNamed('clientId'),
            userId: anyNamed('userId'),
          ),
        ).thenAnswer((_) async => errorResponse(404));

        expect(
          await repository.isUserUsingMobileNumberAsFallback(user),
          isFalse,
        );
      });
    });

    group('setUseMobileNumberAsFallback', () {
      test('sends the current app settings with the new flag', () async {
        stubSettings(settingsJson(fallback: false));
        when(
          service.updateUserSettings(
            clientId: anyNamed('clientId'),
            userId: anyNamed('userId'),
            body: anyNamed('body'),
          ),
        ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

        final updated = await repository.setUseMobileNumberAsFallback(
          user,
          enable: true,
        );

        expect(updated, isTrue);
        verify(
          service.updateUserSettings(
            clientId: '42',
            userId: 'user-uuid',
            body: {
              'app': {
                'mobile_number': TestFactory.mobileNumber,
                'use_mobile_number_as_fallback': true,
                'voip_account': {'id': 'voip-id'},
              },
            },
          ),
        );
      });

      testWidgets('returns false when fetching keeps failing', (tester) async {
        when(
          service.getUserSettings(
            clientId: anyNamed('clientId'),
            userId: anyNamed('userId'),
          ),
        ).thenAnswer((_) async => errorResponse(500));

        bool? result;
        repository
            .setUseMobileNumberAsFallback(user, enable: true)
            .then((r) => result = r);
        await tester.pump(const Duration(seconds: 5));

        expect(result, isFalse);
        verifyNever(
          service.updateUserSettings(
            clientId: anyNamed('clientId'),
            userId: anyNamed('userId'),
            body: anyNamed('body'),
          ),
        );
      });

      testWidgets('returns false when updating keeps failing', (tester) async {
        stubSettings(settingsJson());
        when(
          service.updateUserSettings(
            clientId: anyNamed('clientId'),
            userId: anyNamed('userId'),
            body: anyNamed('body'),
          ),
        ).thenAnswer((_) async => errorResponse(400));

        bool? result;
        repository
            .setUseMobileNumberAsFallback(user, enable: false)
            .then((r) => result = r);
        await tester.pump(const Duration(seconds: 5));

        expect(result, isFalse);
      });
    });
  });
}
