import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_exception.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/domain/usecases/business_availability/temporary_redirect/setup_temporary_redirect.dart';

import '../../../../test_factory.dart';
import 'temporary_redirect_test_setup.dart';

void main() {
  final endingAt = DateTime.utc(2027, 3, 14, 17, 30);
  final voicemail = TestFactory.voicemailAccount();

  late TemporaryRedirectTestSetup setup;

  setUp(() async {
    setup = TemporaryRedirectTestSetup();
    await setup.register();
  });

  Future<void> start() =>
      StartTemporaryRedirect()(voicemailAccount: voicemail, endingAt: endingAt);

  test('creates a redirect to the voicemail until the given time', () async {
    await start();

    final captured = verify(
      setup.businessAvailability.createTemporaryRedirect(
        user: captureAnyNamed('user'),
        temporaryRedirect: captureAnyNamed('temporaryRedirect'),
      ),
    ).captured;
    expect((captured[0] as User).uuid, setup.user.uuid);
    expect(
      captured[1],
      TemporaryRedirect(
        endsAt: endingAt,
        destination: TemporaryRedirectDestination.voicemail(voicemail),
      ),
    );
  });

  test('tracks when the redirect ends', () async {
    await start();

    verify(
      setup.metrics.track('temporary-redirect-started', {
        'ending-at': '2027-03-14T17:30:00.000Z',
      }),
    ).called(1);
  });

  test('refreshes and announces the redirect that was set up', () async {
    final created = TestFactory.temporaryRedirect(endsAt: endingAt);
    setup.givenCurrent(created);

    await start();
    await pumpEventQueue();

    expect(setup.storedRedirect, created);
    expect(
      setup.redirectEvents.last,
      TemporaryRedirectDidChangeEvent(current: created),
    );
  });

  test('does not track or announce a redirect that failed', () async {
    when(
      setup.businessAvailability.createTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: anyNamed('temporaryRedirect'),
      ),
    ).thenAnswer((_) async => throw NoTemporaryRedirectSetupException());

    await expectLater(
      start(),
      throwsA(isA<NoTemporaryRedirectSetupException>()),
    );
    await pumpEventQueue();

    verifyZeroInteractions(setup.metrics);
    expect(setup.redirectEvents, isEmpty);
  });
}
