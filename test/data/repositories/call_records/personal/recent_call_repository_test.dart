import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/repositories/call_records/personal/recent_call_repository.dart';

import '../../../../mocks.dart';
import '../../chopper_responses.dart';
import '../call_record_json.dart';

void main() {
  late MockVoipgridService service;
  late RecentCallRepository repository;

  setUp(() {
    provideDummyResponses();
    service = MockVoipgridService();
    repository = RecentCallRepository(service);
  });

  void stubCalls(List<dynamic> body) => when(
    service.getPersonalCalls(
      pageNumber: anyNamed('pageNumber'),
      answered: anyNamed('answered'),
    ),
  ).thenAnswer((_) async => successResponse(body));

  test('maps the call records', () async {
    stubCalls([callRecordJson(summary: 'Asked about invoices')]);

    final records = await repository.getRecentCalls(page: 1);

    expect(records, [
      CallRecord.withoutContact(
        id: 'call-id',
        callType: CallType.outside,
        callDirection: Direction.inbound,
        answered: true,
        answeredElsewhere: false,
        duration: const Duration(seconds: 75),
        date: DateTime.utc(2026, 11, 30, 10, 15),
        caller: const CallParty(
          number: '+31201234567',
          type: CallerType.other,
          name: 'Acme',
        ),
        destination: const CallParty(
          number: '201',
          type: CallerType.app,
          name: 'Mobile app',
        ),
        summary: 'Asked about invoices',
      ),
    ]);
  });

  test('requests the given page of all calls', () async {
    stubCalls([]);

    await repository.getRecentCalls(page: 3);

    verify(service.getPersonalCalls(pageNumber: 3));
  });

  test('only requests unanswered calls for missed calls', () async {
    stubCalls([]);

    await repository.getRecentCalls(page: 1, onlyMissedCalls: true);

    verify(service.getPersonalCalls(answered: false));
  });

  test('only keeps inbound calls for missed calls', () async {
    stubCalls([
      callRecordJson(id: 'inbound', answered: false),
      callRecordJson(id: 'outbound', answered: false, direction: 'outgoing'),
    ]);

    final records = await repository.getRecentCalls(
      page: 1,
      onlyMissedCalls: true,
    );

    expect(records.map((r) => r.id), ['inbound']);
  });

  test('keeps outbound calls when not only missed calls', () async {
    stubCalls([
      callRecordJson(id: 'inbound'),
      callRecordJson(id: 'outbound', direction: 'outgoing'),
    ]);

    final records = await repository.getRecentCalls(page: 1);

    expect(records.map((r) => r.id), ['inbound', 'outbound']);
  });

  test('treats an outbound colleague call to an app as inbound', () async {
    stubCalls([
      callRecordJson(
        id: 'between-own-accounts',
        type: 'colleague_call',
        direction: 'outgoing',
        answered: false,
      ),
    ]);

    final records = await repository.getRecentCalls(
      page: 1,
      onlyMissedCalls: true,
    );

    expect(records.single.isInbound, isTrue);
  });

  test('is empty for an empty page', () async {
    stubCalls([]);

    expect(await repository.getRecentCalls(page: 1), isEmpty);
  });

  test('is empty when the request fails', () async {
    when(
      service.getPersonalCalls(
        pageNumber: anyNamed('pageNumber'),
        answered: anyNamed('answered'),
      ),
    ).thenAnswer((_) async => errorResponse(500));

    expect(await repository.getRecentCalls(page: 1), isEmpty);
  });

  test('asserts that pages start at 1', () {
    expect(
      () => repository.getRecentCalls(page: 0),
      throwsA(isA<AssertionError>()),
    );
  });
}
