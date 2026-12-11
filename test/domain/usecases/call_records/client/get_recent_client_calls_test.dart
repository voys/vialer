import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/domain/usecases/call_records/client/get_recent_client_calls.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';

void main() {
  late MockClientCallsRepository clientCalls;
  late MockCallRecordContactPopulator populator;
  late GetRecentClientCallsUseCase getRecentClientCalls;

  setUp(() {
    clientCalls = MockClientCallsRepository();
    populator = MockCallRecordContactPopulator();
    getRecentClientCalls = GetRecentClientCallsUseCase(clientCalls, populator);
  });

  test('returns the first page of client calls with contacts', () async {
    final records = [TestFactory.clientCallRecord()];
    final populated = [records.single.withContact()];
    when(
      clientCalls.getCalls(onlyMissedCalls: false),
    ).thenAnswer((_) async => records);
    when(
      populator.populateForClientCalls(records),
    ).thenAnswer((_) async => populated);

    expect(await getRecentClientCalls(), populated);
  });

  test('passes the page and missed call filter', () async {
    await getRecentClientCalls(page: 3, onlyMissedCalls: true);

    verify(clientCalls.getCalls(page: 3, onlyMissedCalls: true)).called(1);
  });

  test('passes on a failure to fetch the calls', () async {
    when(
      clientCalls.getCalls(
        page: anyNamed('page'),
        onlyMissedCalls: anyNamed('onlyMissedCalls'),
      ),
    ).thenAnswer((_) async => throw Exception('offline'));

    await expectLater(getRecentClientCalls(), throwsException);
    verifyZeroInteractions(populator);
  });
}
