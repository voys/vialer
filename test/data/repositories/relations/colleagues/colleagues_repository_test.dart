import 'package:chopper/chopper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voipgrid/voipgrid_api_resource_collector.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late MockStorageRepository storage;
  late ColleaguesRepository repository;

  User user({Set<Permission> permissions = const {}}) => TestFactory.user(
    uuid: 'logged-in-uuid',
    client: TestFactory.client(id: 42),
    permissions: permissions,
  );

  Response<List<dynamic>> page(List<dynamic> items) => successResponse(
    items,
    headers: {'link': '<https://example.com>; rel="last"'},
  );

  setUp(() {
    provideDummyResponses();
    service = MockVoipgridService();
    storage = MockStorageRepository();
    repository = ColleaguesRepository(
      service,
      VoipgridApiResourceCollector(),
      storage,
    );
  });

  group('fetchColleagues', () {
    test('maps users when allowed to view colleagues', () async {
      when(service.getUsers('42')).thenAnswer(
        (_) async => page([
          {'id': 'a', 'name': 'Alice'},
          {'id': 'b', 'name': 'Bob'},
        ]),
      );

      final colleagues = await repository.fetchColleagues(
        user(permissions: {Permission.canViewColleagues}),
      );

      expect(colleagues, [
        const Colleague(id: 'a', name: 'Alice', context: []),
        const Colleague(id: 'b', name: 'Bob', context: []),
      ]);
      verifyNever(
        service.getUnconnectedVoipAccounts(any, page: anyNamed('page')),
      );
    });

    test('maps only active voip accounts when allowed to view them', () async {
      when(service.getUnconnectedVoipAccounts('42')).thenAnswer(
        (_) async => page([
          {
            'id': 'v1',
            'description': 'Reception phone',
            'internal_number': '200',
            'status': 'active',
          },
          {
            'id': 'v2',
            'description': 'Old phone',
            'internal_number': '201',
            'status': 'disabled',
          },
          {'id': 'v3', 'description': 'No status', 'internal_number': '202'},
        ]),
      );

      final colleagues = await repository.fetchColleagues(
        user(permissions: {Permission.canViewVoipAccounts}),
      );

      expect(colleagues, [
        const Colleague.unconnectedVoipAccount(
          id: 'v1',
          name: 'Reception phone',
          number: '200',
        ),
      ]);
      verifyNever(service.getUsers(any, page: anyNamed('page')));
    });

    test('lists users before voip accounts', () async {
      when(service.getUsers('42')).thenAnswer(
        (_) async => page([
          {'id': 'a', 'name': 'Alice'},
        ]),
      );
      when(service.getUnconnectedVoipAccounts('42')).thenAnswer(
        (_) async => page([
          {
            'id': 'v1',
            'description': 'Reception phone',
            'internal_number': '200',
            'status': 'active',
          },
        ]),
      );

      final colleagues = await repository.fetchColleagues(
        user(
          permissions: {
            Permission.canViewColleagues,
            Permission.canViewVoipAccounts,
          },
        ),
      );

      expect(colleagues.map((c) => c.id), ['a', 'v1']);
    });

    test('leaves out the logged in user', () async {
      when(service.getUsers('42')).thenAnswer(
        (_) async => page([
          {'id': 'logged-in-uuid', 'name': 'Me'},
          {'id': 'a', 'name': 'Alice'},
        ]),
      );

      final colleagues = await repository.fetchColleagues(
        user(permissions: {Permission.canViewColleagues}),
      );

      expect(colleagues.map((c) => c.id), ['a']);
    });

    test('fetches every page', () async {
      when(service.getUsers('42')).thenAnswer(
        (_) async => successResponse(
          [
            {'id': 'a', 'name': 'Alice'},
          ],
          headers: {'link': '<https://example.com?page=2>; rel="next"'},
        ),
      );
      when(service.getUsers('42', page: 2)).thenAnswer(
        (_) async => page([
          {'id': 'b', 'name': 'Bob'},
        ]),
      );

      final colleagues = await repository.fetchColleagues(
        user(permissions: {Permission.canViewColleagues}),
      );

      expect(colleagues.map((c) => c.id), ['a', 'b']);
    });

    test('is empty without any permissions', () async {
      expect(await repository.fetchColleagues(user()), isEmpty);
      verifyZeroInteractions(service);
    });

    test('is empty when the request fails', () async {
      when(
        service.getUsers(any, page: anyNamed('page')),
      ).thenAnswer((_) async => errorResponse(500));

      final colleagues = await repository.fetchColleagues(
        user(permissions: {Permission.canViewColleagues}),
      );

      expect(colleagues, isEmpty);
    });
  });

  test('reads the cache from storage', () {
    final colleagues = [TestFactory.colleague()];
    when(storage.colleagues).thenReturn(colleagues);

    expect(repository.getColleaguesFromCache(), colleagues);
  });

  test('updates the cache in storage', () {
    final colleagues = [TestFactory.unconnectedVoipAccount()];

    repository.updateColleaguesCache(colleagues);

    verify(storage.colleagues = colleagues);
  });
}
