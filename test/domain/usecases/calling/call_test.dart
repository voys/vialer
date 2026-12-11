import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/call_through/call_through_exception.dart';
import 'package:vialer/data/repositories/calling/call_through/call_through.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/legacy/memory_storage_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/call.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  const regionNumber = '+31858889999';

  late MockVoipRepository voip;
  late MockCallThroughRepository callThrough;
  late MemoryStorageRepository memory;
  late StorageRepository storage;

  setUp(() async {
    storage = await registerInMemoryStorage(user: TestFactory.user());
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    callThrough = MockCallThroughRepository();
    registerMock<CallThroughRepository>(callThrough);
    registerMock<MetricsRepository>(MockMetricsRepository());
    memory = registerMock<MemoryStorageRepository>(MemoryStorageRepository());
    when(
      callThrough.retrieveRegionNumber(any, user: anyNamed('user')),
    ).thenAnswer((_) async => regionNumber);
  });

  group('over voip', () {
    test('calls the destination', () async {
      await CallUseCase()(destination: TestFactory.mobileNumber, useVoip: true);

      verify(voip.call(TestFactory.mobileNumber)).called(1);
      verifyZeroInteractions(callThrough);
    });

    test('strips dashes and parentheses from the destination', () async {
      await CallUseCase()(destination: '(020)-123-4567', useVoip: true);

      verify(voip.call('0201234567')).called(1);
    });

    test('remembers the destination as dialed, as entered', () async {
      await CallUseCase()(destination: '06-12345678', useVoip: true);

      expect(storage.lastDialedNumber, '06-12345678');
    });

    test('does not remember a destination that failed to call', () async {
      when(voip.call(any)).thenAnswer((_) async => throw Exception('failed'));

      await expectLater(
        CallUseCase()(destination: TestFactory.mobileNumber, useVoip: true),
        throwsException,
      );

      expect(storage.lastDialedNumber, isNull);
    });
  });

  group('over call-through', () {
    test('calls the region number for the destination', () async {
      await CallUseCase()(destination: '06-12345678', useVoip: false);

      verify(
        callThrough.retrieveRegionNumber('06-12345678', user: anyNamed('user')),
      ).called(1);
      verify(
        callThrough('0612345678', regionNumber, user: anyNamed('user')),
      ).called(1);
      verifyZeroInteractions(voip);
    });

    test('uses a region number that was retrieved before', () async {
      memory.regionNumber = '+31858880000';

      await CallUseCase()(
        destination: TestFactory.mobileNumber,
        useVoip: false,
      );

      verify(
        callThrough(
          TestFactory.mobileNumber,
          '+31858880000',
          user: anyNamed('user'),
        ),
      ).called(1);
      verifyNever(
        callThrough.retrieveRegionNumber(any, user: anyNamed('user')),
      );
    });

    test('forgets the region number after calling', () async {
      await CallUseCase()(
        destination: TestFactory.mobileNumber,
        useVoip: false,
      );

      expect(memory.regionNumber, isNull);
    });

    test('remembers the destination as dialed', () async {
      await CallUseCase()(
        destination: TestFactory.mobileNumber,
        useVoip: false,
      );

      expect(storage.lastDialedNumber, TestFactory.mobileNumber);
    });

    test('does not call when the region number is unavailable', () async {
      when(
        callThrough.retrieveRegionNumber(any, user: anyNamed('user')),
      ).thenThrow(NoMobileNumberException());

      await expectLater(
        CallUseCase()(destination: TestFactory.mobileNumber, useVoip: false),
        throwsA(isA<NoMobileNumberException>()),
      );

      verifyNever(callThrough(any, any, user: anyNamed('user')));
      expect(storage.lastDialedNumber, isNull);
    });
  });
}
