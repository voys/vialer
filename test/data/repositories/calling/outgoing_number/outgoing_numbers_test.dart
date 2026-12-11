import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late OutgoingNumbersRepository repository;

  final client = TestFactory.client(id: 42, uuid: 'client-uuid');
  final user = TestFactory.user(
    client: client,
    appAccountUrl: Uri.parse('https://example.com/api/appaccount/123/'),
  );

  setUp(() {
    provideDummyResponses();
    service = MockVoipgridService();
    repository = OutgoingNumbersRepository(service);
  });

  group('getOutgoingNumbersAvailableToClient', () {
    Map<String, dynamic> number(String number, String description) => {
      'number': number,
      'description': description,
    };

    void stubPage(int page, List<Map<String, dynamic>> items, {String? next}) =>
        when(
          service.getClientBusinessNumbers(
            clientUuid: 'client-uuid',
            page: page,
          ),
        ).thenAnswer(
          (_) async => successResponse({'items': items, 'next': next}),
        );

    test('returns the numbers with their descriptions', () async {
      stubPage(1, [
        number('+31201234567', 'Main'),
        number('+31207654321', 'Sales'),
      ]);

      final numbers = await repository.getOutgoingNumbersAvailableToClient(
        client,
      );

      expect(numbers, [
        const OutgoingNumber.unsuppressed('+31201234567'),
        const OutgoingNumber.unsuppressed('+31207654321'),
      ]);
      expect(numbers.map((n) => n.descriptionOrEmpty), ['Main', 'Sales']);
    });

    test('follows the next pages', () async {
      stubPage(1, [number('+31201234567', 'Main')], next: 'page-2');
      stubPage(2, [number('+31207654321', 'Sales')], next: 'page-3');
      stubPage(3, [number('+31209999999', 'Support')]);

      final numbers = await repository.getOutgoingNumbersAvailableToClient(
        client,
      );

      expect(numbers.map((n) => n.valueOrEmpty), [
        '+31201234567',
        '+31207654321',
        '+31209999999',
      ]);
    });

    test('stops at an empty next', () async {
      stubPage(1, [number('+31201234567', 'Main')], next: '');

      await repository.getOutgoingNumbersAvailableToClient(client);

      verifyNever(
        service.getClientBusinessNumbers(clientUuid: 'client-uuid', page: 2),
      );
    });

    test('removes consecutive duplicates', () async {
      stubPage(1, [
        number('+31201234567', 'Main'),
        number('+31201234567', 'Main again'),
      ]);

      final numbers = await repository.getOutgoingNumbersAvailableToClient(
        client,
      );

      expect(numbers.single.valueOrEmpty, '+31201234567');
    });

    test('is empty when the first request fails', () async {
      when(
        service.getClientBusinessNumbers(
          clientUuid: anyNamed('clientUuid'),
          page: anyNamed('page'),
        ),
      ).thenAnswer((_) async => errorResponse(500));

      expect(
        await repository.getOutgoingNumbersAvailableToClient(client),
        isEmpty,
      );
    });

    test('keeps earlier pages when a later request fails', () async {
      stubPage(1, [number('+31201234567', 'Main')], next: 'page-2');
      when(
        service.getClientBusinessNumbers(clientUuid: 'client-uuid', page: 2),
      ).thenAnswer((_) async => errorResponse(500));

      final numbers = await repository.getOutgoingNumbersAvailableToClient(
        client,
      );

      expect(numbers.single.valueOrEmpty, '+31201234567');
    });
  });

  group('changeOutgoingNumber', () {
    test('updates the app account of the user', () async {
      when(
        service.updateVoipAccount(any, any, any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      final changed = await repository.changeOutgoingNumber(
        user: user,
        number: '+31201234567',
      );

      expect(changed, isTrue);
      verify(
        service.updateVoipAccount('42', '123', {
          'outgoing_caller_identification': {'phone_number': '+31201234567'},
        }),
      );
    });

    test('suppressing sends "suppress"', () async {
      when(
        service.updateVoipAccount(any, any, any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      await repository.suppressOutgoingNumber(user: user);

      verify(
        service.updateVoipAccount('42', '123', {
          'outgoing_caller_identification': {'phone_number': 'suppress'},
        }),
      );
    });

    testWidgets('retries and returns false when every attempt fails', (
      tester,
    ) async {
      when(
        service.updateVoipAccount(any, any, any),
      ).thenAnswer((_) async => errorResponse(500));

      bool? result;
      repository
          .changeOutgoingNumber(user: user, number: '+31201234567')
          .then((r) => result = r);
      await tester.pump(const Duration(seconds: 5));

      expect(result, isFalse);
      verify(service.updateVoipAccount(any, any, any)).called(4);
    });

    testWidgets('returns true when a retry succeeds', (tester) async {
      var attempts = 0;
      when(service.updateVoipAccount(any, any, any)).thenAnswer(
        (_) async => ++attempts == 1
            ? errorResponse(500)
            : successResponse(<String, dynamic>{}),
      );

      bool? result;
      repository
          .changeOutgoingNumber(user: user, number: '+31201234567')
          .then((r) => result = r);
      await tester.pump(const Duration(seconds: 1));

      expect(result, isTrue);
      await tester.pump(const Duration(seconds: 5));
      expect(attempts, 2);
    });
  });
}
