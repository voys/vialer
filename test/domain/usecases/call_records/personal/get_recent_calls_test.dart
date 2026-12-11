import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/colltacts/contact_populator.dart';
import 'package:vialer/data/repositories/call_records/personal/recent_call_repository.dart';
import 'package:vialer/domain/usecases/call_records/personal/get_recent_calls.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockRecentCallRepository recentCalls;
  late MockCallRecordContactPopulator populator;

  setUp(() {
    recentCalls = MockRecentCallRepository();
    registerMock<RecentCallRepository>(recentCalls);
    populator = MockCallRecordContactPopulator();
    registerMock<CallRecordContactPopulator>(populator);
  });

  test('returns the calls of the page with their contacts', () async {
    final records = [TestFactory.callRecord(), TestFactory.callRecord()];
    final contact = TestFactory.contact();
    final populated = [
      records.first.withContact(contact),
      records.last.withContact(null),
    ];
    when(
      recentCalls.getRecentCalls(page: 2),
    ).thenAnswer((_) async => records);
    when(populator.populate(records)).thenAnswer((_) async => populated);

    expect(await GetRecentCallsUseCase()(page: 2), populated);
  });

  test('only asks for missed calls when requested', () async {
    await GetRecentCallsUseCase()(page: 1, onlyMissedCalls: true);

    verify(
      recentCalls.getRecentCalls(page: 1, onlyMissedCalls: true),
    ).called(1);
  });

  test('returns an empty list when there are no calls', () async {
    expect(await GetRecentCallsUseCase()(page: 1), isEmpty);
  });

  test('rejects a page before the first one', () {
    expect(
      () => GetRecentCallsUseCase()(page: 0),
      throwsA(isA<AssertionError>()),
    );
  });

  test('passes on a failure to fetch the calls', () async {
    when(
      recentCalls.getRecentCalls(
        page: anyNamed('page'),
        onlyMissedCalls: anyNamed('onlyMissedCalls'),
      ),
    ).thenThrow(Exception('offline'));

    await expectLater(GetRecentCallsUseCase()(page: 1), throwsException);
    verifyZeroInteractions(populator);
  });
}
