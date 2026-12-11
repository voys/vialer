import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/call_records/client/client_calls.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../chopper_responses.dart';
import '../call_record_json.dart';

void main() {
  late MockVoipgridService service;
  late StorageRepository storage;
  late ClientCallsRepository repository;

  setUp(() async {
    provideDummyResponses();
    service = MockVoipgridService();
    storage = await registerInMemoryStorage();
    repository = ClientCallsRepository(service, storage);
  });

  void stubCalls(List<dynamic> body) => when(
    service.getCalls(
      pageNumber: anyNamed('pageNumber'),
      answered: anyNamed('answered'),
    ),
  ).thenAnswer((_) async => successResponse(body));

  Map<String, dynamic> party(int? voipAccountId) => {
    'type': voipAccountId != null ? 'account' : 'other',
    'phone_number': '+31201234567',
    'dialed_number': '+31207654321',
    if (voipAccountId != null)
      'voip_account': voipAccountJson(id: voipAccountId),
  };

  test('marks calls to and from the users own phone accounts', () async {
    storage.availableDestinations = [
      TestFactory.phoneAccount(id: 101),
      TestFactory.fixedDestination(id: 102),
    ];
    stubCalls([
      callRecordJson(id: 'to-user', from: party(null), to: party(101)),
      callRecordJson(id: 'to-colleague', from: party(null), to: party(200)),
      callRecordJson(id: 'from-user', from: party(101), to: party(200)),
      callRecordJson(id: 'outside', from: party(null), to: party(null)),
      callRecordJson(id: 'to-fixed-id', from: party(null), to: party(102)),
    ]);

    final records = {
      for (final r in await repository.getCalls(onlyMissedCalls: false))
        r.id: r,
    };

    expect(records['to-user']!.didTargetLoggedInUser, isTrue);
    expect(records['to-user']!.didTargetColleague, isFalse);
    expect(records['to-user']!.wasInitiatedByColleague, isFalse);

    expect(records['to-colleague']!.didTargetLoggedInUser, isFalse);
    expect(records['to-colleague']!.didTargetColleague, isTrue);

    expect(records['from-user']!.wasInitiatedByLoggedInUser, isTrue);
    expect(records['from-user']!.wasInitiatedByColleague, isFalse);
    expect(records['from-user']!.didTargetColleague, isTrue);

    expect(records['outside']!.didTargetLoggedInUser, isFalse);
    expect(records['outside']!.didTargetColleague, isFalse);
    expect(records['outside']!.wasInitiatedByLoggedInUser, isFalse);
    expect(records['outside']!.wasInitiatedByColleague, isFalse);

    expect(records['to-fixed-id']!.didTargetLoggedInUser, isFalse);
  });

  test(
    'treats every voip account as a colleague without destinations',
    () async {
      stubCalls([callRecordJson(from: party(101), to: party(102))]);

      final record = (await repository.getCalls(onlyMissedCalls: false)).single;

      expect(record.wasInitiatedByColleague, isTrue);
      expect(record.didTargetColleague, isTrue);
    },
  );

  test('requests the given page of all calls', () async {
    stubCalls([]);

    await repository.getCalls(onlyMissedCalls: false, page: 4);

    verify(service.getCalls(pageNumber: 4));
  });

  test('only requests unanswered inbound calls for missed calls', () async {
    stubCalls([
      callRecordJson(id: 'inbound', answered: false),
      callRecordJson(id: 'outbound', answered: false, direction: 'outgoing'),
    ]);

    final records = await repository.getCalls(onlyMissedCalls: true);

    expect(records.map((r) => r.id), ['inbound']);
    verify(service.getCalls(answered: false));
  });

  test('is empty when the request fails', () async {
    when(
      service.getCalls(
        pageNumber: anyNamed('pageNumber'),
        answered: anyNamed('answered'),
      ),
    ).thenAnswer((_) async => errorResponse(500));

    expect(await repository.getCalls(onlyMissedCalls: false), isEmpty);
  });
}
