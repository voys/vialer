import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';
import 'package:vialer/data/repositories/voicemail/voicemail_account_repository.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late VoicemailAccountsRepository repository;

  final client = TestFactory.client(id: 42);

  setUp(() {
    provideDummyResponses();
    service = MockVoipgridService();
    repository = VoicemailAccountsRepository(service);
  });

  test('collects voicemail accounts from every page', () async {
    when(service.getVoicemailAccounts('42')).thenAnswer(
      (_) async => successResponse({
        'next': 'page-2',
        'items': [
          {'id': 1, 'name': 'Reception', 'description': null, 'uuid': 'a'},
        ],
      }),
    );
    when(service.getVoicemailAccounts('42', page: 2)).thenAnswer(
      (_) async => successResponse({
        'next': null,
        'items': [
          {'id': '2', 'name': 'Sales', 'description': 'Team'},
        ],
      }),
    );

    expect(await repository.getVoicemailAccounts(client), const [
      VoicemailAccount(
        id: '1',
        name: 'Reception',
        description: null,
        uuid: 'a',
      ),
      VoicemailAccount(id: '2', name: 'Sales', description: 'Team'),
    ]);
  });

  test('is empty when the request fails', () async {
    when(
      service.getVoicemailAccounts(any, page: anyNamed('page')),
    ).thenAnswer((_) async => errorResponse(500));

    expect(await repository.getVoicemailAccounts(client), isEmpty);
  });

  test('keeps the first page when a later page fails', () async {
    when(service.getVoicemailAccounts('42')).thenAnswer(
      (_) async => successResponse({
        'next': 'page-2',
        'items': [
          {'id': 1, 'name': 'Reception', 'description': null},
        ],
      }),
    );
    when(
      service.getVoicemailAccounts('42', page: 2),
    ).thenAnswer((_) async => errorResponse(500));

    final accounts = await repository.getVoicemailAccounts(client);

    expect(accounts.map((a) => a.id), ['1']);
  });
}
