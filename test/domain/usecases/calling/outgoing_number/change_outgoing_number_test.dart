import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/outgoing_number/change_outgoing_number.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockOutgoingNumbersRepository outgoingNumbers;
  late MockMetricsRepository metrics;
  late MockAuthRepository auth;
  late StorageRepository storage;
  late User user;

  setUp(() async {
    user = TestFactory.user();
    storage = await registerInMemoryStorage(user: user);
    registerEventBus();
    outgoingNumbers = MockOutgoingNumbersRepository();
    registerMock<OutgoingNumbersRepository>(outgoingNumbers);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);
    when(
      outgoingNumbers.changeOutgoingNumber(
        user: anyNamed('user'),
        number: anyNamed('number'),
      ),
    ).thenAnswer((_) async => true);
    when(
      outgoingNumbers.suppressOutgoingNumber(user: anyNamed('user')),
    ).thenAnswer((_) async => true);
  });

  List<String> recentNumbers() =>
      storage.recentOutgoingNumbers.map((n) => n.valueOrEmpty).toList();

  group('changing to a number', () {
    test('changes the outgoing number of the user', () async {
      final number = TestFactory.outgoingNumber();

      expect(await ChangeOutgoingNumber()(number), isTrue);

      final captured = verify(
        outgoingNumbers.changeOutgoingNumber(
          user: captureAnyNamed('user'),
          number: number.number,
        ),
      ).captured;
      expect((captured.single as User).uuid, user.uuid);
      verifyNever(
        outgoingNumbers.suppressOutgoingNumber(user: anyNamed('user')),
      );
    });

    test('tracks the change', () async {
      await ChangeOutgoingNumber()(TestFactory.outgoingNumber());

      verify(metrics.track('outgoing-number-changed')).called(1);
    });

    test('returns false when the change failed', () async {
      when(
        outgoingNumbers.changeOutgoingNumber(
          user: anyNamed('user'),
          number: anyNamed('number'),
        ),
      ).thenAnswer((_) async => false);

      expect(
        await ChangeOutgoingNumber()(TestFactory.outgoingNumber()),
        isFalse,
      );
    });

    test('remembers the number as most recent', () async {
      final first = TestFactory.outgoingNumber();
      final second = TestFactory.outgoingNumber();

      await ChangeOutgoingNumber()(first);
      await ChangeOutgoingNumber()(second);

      expect(recentNumbers(), [second.number, first.number]);
    });

    test('moves a recent number to the front without duplicating', () async {
      final first = TestFactory.outgoingNumber();
      final second = TestFactory.outgoingNumber();

      await ChangeOutgoingNumber()(first);
      await ChangeOutgoingNumber()(second);
      await ChangeOutgoingNumber()(first);

      expect(recentNumbers(), [first.number, second.number]);
    });

    test('remembers at most five recent numbers', () async {
      final numbers = List.generate(7, (_) => TestFactory.outgoingNumber());

      for (final number in numbers) {
        await ChangeOutgoingNumber()(number);
      }

      expect(
        recentNumbers(),
        numbers.reversed.take(5).map((n) => n.number).toList(),
      );
    });

    test('keeps asking not to prompt unless told to reset', () async {
      storage.doNotShowOutgoingNumberSelector = true;

      await ChangeOutgoingNumber()(TestFactory.outgoingNumber());

      expect(storage.doNotShowOutgoingNumberSelector, isTrue);
    });

    test('prompts again when told to reset', () async {
      storage.doNotShowOutgoingNumberSelector = true;

      await ChangeOutgoingNumber()(
        TestFactory.outgoingNumber(),
        resetDoNotAskAgain: true,
      );

      expect(storage.doNotShowOutgoingNumberSelector, isFalse);
    });
  });

  group('suppressing the number', () {
    test('suppresses the outgoing number of the user', () async {
      expect(
        await ChangeOutgoingNumber()(const OutgoingNumber.suppressed()),
        isTrue,
      );

      verify(
        outgoingNumbers.suppressOutgoingNumber(user: anyNamed('user')),
      ).called(1);
      verifyNever(
        outgoingNumbers.changeOutgoingNumber(
          user: anyNamed('user'),
          number: anyNamed('number'),
        ),
      );
    });

    test('tracks the suppression', () async {
      await ChangeOutgoingNumber()(const OutgoingNumber.suppressed());

      verify(metrics.track('outgoing-number-suppressed')).called(1);
      verifyNever(metrics.track('outgoing-number-changed'));
    });

    test('returns false when suppressing failed', () async {
      when(
        outgoingNumbers.suppressOutgoingNumber(user: anyNamed('user')),
      ).thenAnswer((_) async => false);

      expect(
        await ChangeOutgoingNumber()(const OutgoingNumber.suppressed()),
        isFalse,
      );
    });

    test('does not remember suppression as a recent number', () async {
      await ChangeOutgoingNumber()(const OutgoingNumber.suppressed());

      expect(storage.recentOutgoingNumbers, isEmpty);
    });
  });

  group('refreshing the user', () {
    test('does not refresh by default', () async {
      await ChangeOutgoingNumber()(TestFactory.outgoingNumber());
      await pumpEventQueue();

      verifyNever(auth.getUserFromCredentials(any));
    });

    test('refreshes the user after changing the number', () async {
      await ChangeOutgoingNumber()(
        TestFactory.outgoingNumber(),
        refreshUser: true,
      );
      await pumpEventQueue();

      verify(auth.getUserFromCredentials(null)).called(1);
    });

    test('refreshes the user after suppressing the number', () async {
      await ChangeOutgoingNumber()(
        const OutgoingNumber.suppressed(),
        refreshUser: true,
      );
      await pumpEventQueue();

      verify(auth.getUserFromCredentials(null)).called(1);
    });
  });
}
