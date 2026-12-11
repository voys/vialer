import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/repositories/relations/availability/availability_status_repository.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../chopper_responses.dart';

void main() {
  late MockUserAvailabilityService service;
  late UserAvailabilityStatusRepository repository;

  final user = TestFactory.user(
    uuid: 'user-uuid',
    client: TestFactory.client(uuid: 'client-uuid'),
  );

  const serverValues = {
    UserAvailabilityStatus.online: 'available',
    UserAvailabilityStatus.availableForColleagues: 'available_for_colleagues',
    UserAvailabilityStatus.doNotDisturb: 'do_not_disturb',
    UserAvailabilityStatus.offline: 'offline',
  };

  setUp(() {
    provideDummyResponses();
    service = MockUserAvailabilityService();
    repository = UserAvailabilityStatusRepository(service);
  });

  group('getAvailabilityStatus', () {
    void stubStatus(String status) => when(
      service.getAvailabilityStatus(
        clientUuid: 'client-uuid',
        userUuid: 'user-uuid',
      ),
    ).thenAnswer((_) async => successResponse({'status': status}));

    for (final MapEntry(key: status, value: value) in serverValues.entries) {
      test('maps "$value" to $status', () async {
        stubStatus(value);

        expect(await repository.getAvailabilityStatus(user), status);
      });
    }

    test('falls back to online for an unknown status', () async {
      stubStatus('in_a_meeting');

      expect(
        await repository.getAvailabilityStatus(user),
        UserAvailabilityStatus.online,
      );
    });

    test('is online when the user has no status yet', () async {
      when(
        service.getAvailabilityStatus(
          clientUuid: anyNamed('clientUuid'),
          userUuid: anyNamed('userUuid'),
        ),
      ).thenAnswer((_) async => errorResponse(404));

      expect(
        await repository.getAvailabilityStatus(user),
        UserAvailabilityStatus.online,
      );
    });

    test('throws when the request fails', () async {
      when(
        service.getAvailabilityStatus(
          clientUuid: anyNamed('clientUuid'),
          userUuid: anyNamed('userUuid'),
        ),
      ).thenAnswer((_) async => errorResponse(500));

      expect(repository.getAvailabilityStatus(user), throwsException);
    });
  });

  group('changeStatus', () {
    for (final MapEntry(key: status, value: value) in serverValues.entries) {
      test('sends "$value" for $status', () async {
        when(
          service.changeAvailabilityStatus(
            any,
            clientUuid: anyNamed('clientUuid'),
            userUuid: anyNamed('userUuid'),
          ),
        ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

        expect(await repository.changeStatus(user, status), isTrue);
        verify(
          service.changeAvailabilityStatus(
            {'status': value},
            clientUuid: 'client-uuid',
            userUuid: 'user-uuid',
          ),
        );
      });
    }

    test('returns false when the request fails', () async {
      when(
        service.changeAvailabilityStatus(
          any,
          clientUuid: anyNamed('clientUuid'),
          userUuid: anyNamed('userUuid'),
        ),
      ).thenAnswer((_) async => errorResponse(500));

      expect(
        await repository.changeStatus(user, UserAvailabilityStatus.offline),
        isFalse,
      );
    });
  });
}
