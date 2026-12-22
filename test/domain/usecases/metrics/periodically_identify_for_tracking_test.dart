import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/metrics/periodically_identify_for_tracking.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;
  late StorageRepository storage;

  setUp(() async {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    when(metrics.isIdentified).thenAnswer((_) async => true);
    final permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.granted);
    registerMock<ContactRepository>(MockContactRepository());
    storage = await registerInMemoryStorage(user: TestFactory.user());
  });

  Future<void> run() async {
    unawaited(PeriodicallyIdentifyForTracking()());
    await pumpEventQueue();
  }

  test('identifies when it never did before', () async {
    await run();

    verify(metrics.identify(any, any));
    expect(
      storage.lastPeriodicIdentifyTime!.difference(DateTime.now()).abs(),
      lessThan(const Duration(minutes: 1)),
    );
  });

  test('identifies again once a day has passed', () async {
    storage.lastPeriodicIdentifyTime = DateTime.now().subtract(
      const Duration(days: 1, minutes: 1),
    );

    await run();

    verify(metrics.identify(any, any));
  });

  test('waits until a day has passed', () async {
    final lastTime = DateTime.now().subtract(const Duration(hours: 23));
    storage.lastPeriodicIdentifyTime = lastTime;

    await run();

    verifyNever(metrics.identify(any, any));
    expect(storage.lastPeriodicIdentifyTime, lastTime.toUtc());
  });

  test('identifies within a day when events have no user yet', () async {
    when(metrics.isIdentified).thenAnswer((_) async => false);
    storage.lastPeriodicIdentifyTime = DateTime.now().subtract(
      const Duration(hours: 23),
    );

    await run();

    verify(metrics.identify(any, any));
  });

  test('does nothing before anyone logged in', () async {
    storage = await registerInMemoryStorage();

    await run();

    verifyNever(metrics.identify(any, any));
    expect(storage.lastPeriodicIdentifyTime, isNull);
  });
}
