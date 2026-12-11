import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/user/settings/listeners/update_availability.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  final appAccount = TestFactory.phoneAccount(id: 1);
  final webphoneAccount = TestFactory.phoneAccount(id: 2);
  final deskPhone = TestFactory.phoneAccount(id: 3);
  final fixedDestination = TestFactory.fixedDestination(id: 4);
  final user = TestFactory.user(
    appAccountUrl: Uri.parse('https://example.com/phoneaccount/1'),
    webphoneAccountId: '2',
  );

  late MockDestinationRepository destinations;
  late MockMetricsRepository metrics;
  late MockResgate resgate;

  setUp(() {
    destinations = MockDestinationRepository();
    metrics = MockMetricsRepository();
    resgate = MockResgate();
    final storage = MockStorageRepository();
    registerMock<DestinationRepository>(destinations);
    registerMock<MetricsRepository>(metrics);
    registerMock<Resgate>(resgate);
    registerMock<StorageRepository>(storage);
    when(storage.availableDestinations).thenReturn([
      appAccount,
      webphoneAccount,
      deskPhone,
      fixedDestination,
    ]);
    when(destinations.setDestination(any)).thenAnswer((_) async => true);
  });

  Future<Map<String, dynamic>> trackedFor(Destination destination) async {
    await UpdateDestinationListener().applySettingsSideEffects(
      user,
      destination.identifier,
    );

    return verify(
          metrics.track('destination-changed', captureAny),
        ).captured.single
        as Map<String, dynamic>;
  }

  test('sets the destination with the chosen id', () async {
    await UpdateDestinationListener().applySettingsSideEffects(user, 3);

    verify(destinations.setDestination(deskPhone)).called(1);
  });

  test('sets not available for -1', () async {
    await UpdateDestinationListener().applySettingsSideEffects(user, -1);

    verify(
      destinations.setDestination(const Destination.notAvailable()),
    ).called(1);
  });

  group('tracking', () {
    test('a change to the app account is tracked as mobile', () async {
      expect(await trackedFor(appAccount), {
        'has-app-account': true,
        'to-phone-account': true,
        'to-fixed-destination': false,
        'to-mobile': true,
        'to-webphone': false,
        'to-desk-phone': false,
        'to-offline': false,
      });
    });

    test('a change to the webphone is tracked as webphone', () async {
      final tracked = await trackedFor(webphoneAccount);

      expect(tracked['to-webphone'], isTrue);
      expect(tracked['to-mobile'], isFalse);
      expect(tracked['to-desk-phone'], isFalse);
    });

    test(
      'a change to another phone account is tracked as desk phone',
      () async {
        final tracked = await trackedFor(deskPhone);

        expect(tracked['to-desk-phone'], isTrue);
        expect(tracked['to-phone-account'], isTrue);
      },
    );

    test('a change to a fixed destination is tracked as such', () async {
      final tracked = await trackedFor(fixedDestination);

      expect(tracked['to-fixed-destination'], isTrue);
      expect(tracked['to-phone-account'], isFalse);
      expect(tracked['to-desk-phone'], isFalse);
    });

    test('a change to not available is tracked as offline', () async {
      final tracked = await trackedFor(const Destination.notAvailable());

      expect(tracked['to-offline'], isTrue);
      expect(tracked['to-desk-phone'], isFalse);
    });

    test('nothing is tracked when setting the destination fails', () async {
      when(destinations.setDestination(any)).thenAnswer((_) async => false);

      await UpdateDestinationListener().applySettingsSideEffects(user, 3);

      verifyNever(metrics.track(any, any));
    });
  });

  group('result', () {
    test('asks to sync when the websocket is not connected', () async {
      final result = await UpdateDestinationListener().applySettingsSideEffects(
        user,
        3,
      );

      expect(result.sync, isTrue);
    });

    test('does not sync when the websocket is connected', () async {
      when(resgate.isConnected).thenReturn(true);

      final result = await UpdateDestinationListener().applySettingsSideEffects(
        user,
        3,
      );

      expect(result.sync, isFalse);
      expect(result.failed, isFalse);
    });
  });
}
