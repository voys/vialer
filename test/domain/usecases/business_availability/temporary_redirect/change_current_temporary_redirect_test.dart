import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_exception.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/domain/usecases/business_availability/temporary_redirect/change_current_temporary_redirect.dart';

import '../../../../test_factory.dart';
import 'temporary_redirect_test_setup.dart';

void main() {
  final redirect = TestFactory.temporaryRedirect(
    id: 'redirect-id',
    endsAt: DateTime.utc(2027, 1, 2, 9),
  );

  late TemporaryRedirectTestSetup setup;

  setUp(() async {
    setup = TemporaryRedirectTestSetup();
    await setup.register(current: TestFactory.temporaryRedirect());
  });

  void givenUpdateFails(Exception exception) => when(
    setup.businessAvailability.updateTemporaryRedirect(
      user: anyNamed('user'),
      temporaryRedirect: anyNamed('temporaryRedirect'),
    ),
  ).thenAnswer((_) async => throw exception);

  test('updates the redirect for the user', () async {
    await ChangeCurrentTemporaryRedirect()(temporaryRedirect: redirect);

    final captured = verify(
      setup.businessAvailability.updateTemporaryRedirect(
        user: captureAnyNamed('user'),
        temporaryRedirect: redirect,
      ),
    ).captured;
    expect((captured.single as User).uuid, setup.user.uuid);
  });

  test('tracks the new end and the id of the redirect', () async {
    await ChangeCurrentTemporaryRedirect()(temporaryRedirect: redirect);

    verify(
      setup.metrics.track('temporary-redirect-changed', {
        'ending-at': '2027-01-02T09:00:00.000Z',
        'id': 'redirect-id',
      }),
    ).called(1);
  });

  test('refreshes and announces the changed redirect', () async {
    setup.givenCurrent(redirect);

    await ChangeCurrentTemporaryRedirect()(temporaryRedirect: redirect);
    await pumpEventQueue();

    expect(setup.storedRedirect, redirect);
    expect(
      setup.redirectEvents.last,
      TemporaryRedirectDidChangeEvent(current: redirect),
    );
  });

  test('quietly does nothing when no redirect is set up anymore', () async {
    givenUpdateFails(NoTemporaryRedirectSetupException());

    await ChangeCurrentTemporaryRedirect()(temporaryRedirect: redirect);
    await pumpEventQueue();

    verifyZeroInteractions(setup.metrics);
    expect(setup.redirectEvents, isEmpty);
  });

  test('passes on other failures', () async {
    givenUpdateFails(Exception('offline'));

    await expectLater(
      ChangeCurrentTemporaryRedirect()(temporaryRedirect: redirect),
      throwsException,
    );
    await pumpEventQueue();

    verifyZeroInteractions(setup.metrics);
    expect(setup.redirectEvents, isEmpty);
  });
}
