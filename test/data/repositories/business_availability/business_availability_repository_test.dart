import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_exception.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../chopper_responses.dart';

void main() {
  late MockBusinessAvailabilityService service;
  late BusinessAvailabilityRepository repository;

  const voicemail = VoicemailAccount(
    id: '12',
    name: 'Reception',
    description: 'After hours',
    uuid: 'voicemail-uuid',
  );

  final user = TestFactory.user(
    client: TestFactory.client(
      uuid: 'client-uuid',
    ).copyWith(voicemailAccounts: () => [voicemail]),
  );

  setUp(() {
    provideDummyResponses();
    service = MockBusinessAvailabilityService();
    repository = BusinessAvailabilityRepository(service);
  });

  group('getCurrentTemporaryRedirect', () {
    void stubRedirect(Map<String, dynamic> body) => when(
      service.getTemporaryRedirect(clientUuid: 'client-uuid'),
    ).thenAnswer((_) async => successResponse(body));

    test('maps the redirect to a known voicemail', () async {
      stubRedirect({
        'id': 'redirect-id',
        'end': '2026-12-31T23:00:00Z',
        'destination': {'type': 'VOICEMAIL', 'id': 12},
      });

      final redirect = await repository.getCurrentTemporaryRedirect(
        user: user,
      );

      expect(
        redirect,
        TemporaryRedirect(
          id: 'redirect-id',
          endsAt: DateTime.utc(2026, 12, 31, 23),
          destination: const TemporaryRedirectDestination.voicemail(voicemail),
        ),
      );
    });

    test('uses an unknown destination for an unknown voicemail', () async {
      stubRedirect({
        'id': 'redirect-id',
        'end': '2026-12-31T23:00:00Z',
        'destination': {'type': 'VOICEMAIL', 'id': 99},
      });

      final redirect = await repository.getCurrentTemporaryRedirect(
        user: user,
      );

      expect(
        redirect!.destination,
        const TemporaryRedirectDestination.unknown(),
      );
    });

    test('is null when there is no redirect', () async {
      stubRedirect({'id': null});

      expect(await repository.getCurrentTemporaryRedirect(user: user), isNull);
    });

    test('is null when the request fails', () async {
      when(
        service.getTemporaryRedirect(clientUuid: anyNamed('clientUuid')),
      ).thenAnswer((_) async => errorResponse(500));

      expect(await repository.getCurrentTemporaryRedirect(user: user), isNull);
    });
  });

  group('createTemporaryRedirect', () {
    final endsAt = DateTime.utc(2026, 12, 31, 23, 30);

    test('sends the end time in UTC and the voicemail', () async {
      when(
        service.setTemporaryRedirect(any, any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      await repository.createTemporaryRedirect(
        user: user,
        temporaryRedirect: TemporaryRedirect(
          endsAt: endsAt.toLocal(),
          destination: const TemporaryRedirectDestination.voicemail(voicemail),
        ),
      );

      verify(
        service.setTemporaryRedirect('client-uuid', {
          'end': '2026-12-31T23:30:00.000Z',
          'destination': {
            'type': 'VOICEMAIL',
            'id': '12',
            'uuid': 'voicemail-uuid',
          },
        }),
      );
    });

    test('leaves out a blank voicemail uuid', () async {
      when(
        service.setTemporaryRedirect(any, any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      await repository.createTemporaryRedirect(
        user: user,
        temporaryRedirect: TemporaryRedirect(
          endsAt: endsAt,
          destination: TemporaryRedirectDestination.voicemail(
            voicemail.copyWith(uuid: ''),
          ),
        ),
      );

      final body =
          verify(service.setTemporaryRedirect(any, captureAny)).captured.single
              as Map<String, dynamic>;
      expect(body['destination'], {'type': 'VOICEMAIL', 'id': '12'});
    });

    test('throws for an unknown destination without a request', () async {
      expect(
        () => repository.createTemporaryRedirect(
          user: user,
          temporaryRedirect: TemporaryRedirect(
            endsAt: endsAt,
            destination: const TemporaryRedirectDestination.unknown(),
          ),
        ),
        throwsA(isA<UnableToRedirectToUnknownDestination>()),
      );
      verifyNever(service.setTemporaryRedirect(any, any));
    });

    test('throws when the request fails', () async {
      when(
        service.setTemporaryRedirect(any, any),
      ).thenAnswer((_) async => errorResponse(400));

      expect(
        repository.createTemporaryRedirect(
          user: user,
          temporaryRedirect: TemporaryRedirect(
            endsAt: endsAt,
            destination: const TemporaryRedirectDestination.voicemail(
              voicemail,
            ),
          ),
        ),
        throwsA(isA<NoTemporaryRedirectSetupException>()),
      );
    });
  });

  group('updateTemporaryRedirect', () {
    final redirect = TemporaryRedirect(
      id: 'redirect-id',
      endsAt: DateTime.utc(2027),
      destination: const TemporaryRedirectDestination.voicemail(voicemail),
    );

    test('updates the redirect by id', () async {
      when(
        service.updateTemporaryRedirect(any, any, any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      await repository.updateTemporaryRedirect(
        user: user,
        temporaryRedirect: redirect,
      );

      verify(
        service.updateTemporaryRedirect('client-uuid', 'redirect-id', {
          'end': '2027-01-01T00:00:00.000Z',
          'destination': {
            'type': 'VOICEMAIL',
            'id': '12',
            'uuid': 'voicemail-uuid',
          },
        }),
      );
    });

    test('throws when the request fails', () async {
      when(
        service.updateTemporaryRedirect(any, any, any),
      ).thenAnswer((_) async => errorResponse(404));

      expect(
        repository.updateTemporaryRedirect(
          user: user,
          temporaryRedirect: redirect,
        ),
        throwsA(isA<NoTemporaryRedirectSetupException>()),
      );
    });
  });

  group('cancelTemporaryRedirect', () {
    final redirect = TemporaryRedirect(
      id: 'redirect-id',
      endsAt: DateTime.utc(2027),
      destination: const TemporaryRedirectDestination.unknown(),
    );

    test(
      'deletes the redirect by id, even with an unknown destination',
      () async {
        when(
          service.deleteTemporaryRedirect(any, any),
        ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

        await repository.cancelTemporaryRedirect(
          user: user,
          temporaryRedirect: redirect,
        );

        verify(service.deleteTemporaryRedirect('client-uuid', 'redirect-id'));
      },
    );

    test('throws when the request fails', () async {
      when(
        service.deleteTemporaryRedirect(any, any),
      ).thenAnswer((_) async => errorResponse(500));

      expect(
        repository.cancelTemporaryRedirect(
          user: user,
          temporaryRedirect: redirect,
        ),
        throwsA(isA<NoTemporaryRedirectSetupException>()),
      );
    });
  });
}
