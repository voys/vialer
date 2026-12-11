import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/voipgrid/app_account.dart';
import 'package:vialer/data/repositories/calling/voip/app_account_repository.dart';

import '../../../../mocks.dart';
import '../../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late AppAccountRepository repository;

  setUp(() {
    provideDummyResponses();
    service = MockVoipgridService();
    repository = AppAccountRepository(service);
  });

  group('get', () {
    void stubProfile(Map<String, dynamic> body) => when(
      service.getMobileProfile(),
    ).thenAnswer((_) async => successResponse(body));

    test('maps the app account', () async {
      stubProfile({
        'appaccount_account_id': '123456789',
        'appaccount_password': 'secret',
        'appaccount_use_encryption': true,
        'appaccount_use_opus': false,
      });

      expect(
        await repository.get(),
        const AppAccount(
          sipUserId: '123456789',
          password: 'secret',
          useEncryption: true,
          useOpus: false,
        ),
      );
    });

    test('accepts a numeric account id', () async {
      stubProfile({
        'appaccount_account_id': 123456789,
        'appaccount_password': 'secret',
        'appaccount_use_encryption': true,
        'appaccount_use_opus': true,
      });

      expect((await repository.get())!.sipUserId, '123456789');
    });

    test('is null when no app account is configured', () async {
      stubProfile({'appaccount_account_id': null});

      expect(await repository.get(), isNull);
    });

    test('is null when the account has no password', () async {
      stubProfile({
        'appaccount_account_id': '123456789',
        'appaccount_password': null,
        'appaccount_use_encryption': true,
        'appaccount_use_opus': true,
      });

      expect(await repository.get(), isNull);
    });

    test('is null for a 404', () async {
      when(
        service.getMobileProfile(),
      ).thenAnswer((_) async => errorResponse(404));

      expect(await repository.get(), isNull);
    });

    test('throws with the status code for other failures', () async {
      when(
        service.getMobileProfile(),
      ).thenAnswer((_) async => errorResponse(500));

      expect(
        repository.get(),
        throwsA(
          isA<RequestException>().having((e) => e.code, 'code', 500),
        ),
      );
    });
  });

  group('getSelectedWebphoneAccountId', () {
    test('returns the id as a string', () async {
      when(
        service.getWebphoneSelectedAccount(),
      ).thenAnswer((_) async => successResponse({'id': 789}));

      expect(await repository.getSelectedWebphoneAccountId(), '789');
    });

    test('is null for a 404', () async {
      when(
        service.getWebphoneSelectedAccount(),
      ).thenAnswer((_) async => errorResponse(404));

      expect(await repository.getSelectedWebphoneAccountId(), isNull);
    });

    test('throws for other failures', () async {
      when(
        service.getWebphoneSelectedAccount(),
      ).thenAnswer((_) async => errorResponse(503));

      expect(
        repository.getSelectedWebphoneAccountId(),
        throwsA(isA<RequestException>()),
      );
    });
  });
}
