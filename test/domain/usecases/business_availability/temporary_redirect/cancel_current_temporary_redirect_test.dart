import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/domain/usecases/business_availability/temporary_redirect/cancel_current_temporary_redirect.dart';

import '../../../../test_factory.dart';
import 'temporary_redirect_test_setup.dart';

void main() {
  late TemporaryRedirectTestSetup setup;

  setUp(() => setup = TemporaryRedirectTestSetup());

  test('cancels the current redirect of the user', () async {
    final current = TestFactory.temporaryRedirect();
    await setup.register(current: current);

    await CancelCurrentTemporaryRedirect()();

    final captured = verify(
      setup.businessAvailability.cancelTemporaryRedirect(
        user: captureAnyNamed('user'),
        temporaryRedirect: current,
      ),
    ).captured;
    expect((captured.single as User).uuid, setup.user.uuid);
    verify(setup.metrics.track('temporary-redirect-cancelled')).called(1);
  });

  test('refreshes and announces that there is no redirect anymore', () async {
    await setup.register(current: TestFactory.temporaryRedirect());
    when(
      setup.businessAvailability.cancelTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: anyNamed('temporaryRedirect'),
      ),
    ).thenAnswer((_) async => setup.givenCurrent(null));

    await CancelCurrentTemporaryRedirect()();
    await pumpEventQueue();

    expect(setup.storedRedirect, isNull);
    expect(setup.redirectEvents.last, TemporaryRedirectDidChangeEvent());
  });

  test('does nothing without a current redirect', () async {
    await setup.register();

    await CancelCurrentTemporaryRedirect()();
    await pumpEventQueue();

    verifyNever(
      setup.businessAvailability.cancelTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: anyNamed('temporaryRedirect'),
      ),
    );
    verifyZeroInteractions(setup.metrics);
  });

  test('does not track a cancellation that failed', () async {
    await setup.register(current: TestFactory.temporaryRedirect());
    when(
      setup.businessAvailability.cancelTemporaryRedirect(
        user: anyNamed('user'),
        temporaryRedirect: anyNamed('temporaryRedirect'),
      ),
    ).thenAnswer((_) async => throw Exception('offline'));

    await expectLater(CancelCurrentTemporaryRedirect()(), throwsException);

    verifyZeroInteractions(setup.metrics);
  });
}
