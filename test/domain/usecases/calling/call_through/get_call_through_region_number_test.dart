import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/call_through/call_through_exception.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/calling/call_through/call_through.dart';
import 'package:vialer/data/repositories/legacy/memory_storage_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/call_through/get_call_through_region_number.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  const destination = TestFactory.mobileNumber;
  const regionNumber = '+31858889999';

  late MockCallThroughRepository callThrough;
  late MockMetricsRepository metrics;
  late MemoryStorageRepository memory;
  late User user;

  setUp(() async {
    user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    callThrough = MockCallThroughRepository();
    registerMock<CallThroughRepository>(callThrough);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    memory = registerMock<MemoryStorageRepository>(MemoryStorageRepository());
  });

  void stubRegionNumber(String forDestination, String regionNumber) => when(
    callThrough.retrieveRegionNumber(forDestination, user: anyNamed('user')),
  ).thenAnswer((_) async => regionNumber);

  test('retrieves the region number for the destination', () async {
    stubRegionNumber(destination, regionNumber);

    final result = await GetCallThroughRegionNumberUseCase()(
      destination: destination,
    );

    expect(result, regionNumber);
    final captured = verify(
      callThrough.retrieveRegionNumber(
        destination,
        user: captureAnyNamed('user'),
      ),
    ).captured;
    expect((captured.single as User).uuid, user.uuid);
  });

  test('remembers the retrieved region number', () async {
    stubRegionNumber(destination, regionNumber);

    await GetCallThroughRegionNumberUseCase()(destination: destination);
    final second = await GetCallThroughRegionNumberUseCase()(
      destination: destination,
    );

    expect(second, regionNumber);
    expect(memory.regionNumber, regionNumber);
    verify(
      callThrough.retrieveRegionNumber(any, user: anyNamed('user')),
    ).called(1);
  });

  test('returns a remembered region number without retrieving it', () async {
    memory.regionNumber = regionNumber;

    final result = await GetCallThroughRegionNumberUseCase()(
      destination: destination,
    );

    expect(result, regionNumber);
    verifyZeroInteractions(callThrough);
  });

  for (final exception in <CallThroughException>[
    NoMobileNumberException(),
    InvalidDestinationException(),
    UnsupportedRegionException(),
    CallThroughException(),
  ]) {
    test('tracks and rethrows a ${exception.runtimeType}', () async {
      when(
        callThrough.retrieveRegionNumber(any, user: anyNamed('user')),
      ).thenThrow(exception);

      await expectLater(
        GetCallThroughRegionNumberUseCase()(destination: destination),
        throwsA(same(exception)),
      );

      verify(
        metrics.track('call-through-region-number-retrieval-failed', {
          'error': exception.runtimeType.toString(),
        }),
      ).called(1);
      expect(memory.regionNumber, isNull);
    });
  }

  test('does not track other errors', () async {
    when(
      callThrough.retrieveRegionNumber(any, user: anyNamed('user')),
    ).thenThrow(StateError('unexpected'));

    await expectLater(
      GetCallThroughRegionNumberUseCase()(destination: destination),
      throwsStateError,
    );

    verifyZeroInteractions(metrics);
    expect(memory.regionNumber, isNull);
  });
}
