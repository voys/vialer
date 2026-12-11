import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vialer/data/models/user/info/build_info.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/presentation/shared/controllers/app_update_checker/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../caller/caller_dependencies.dart';

void main() {
  late StorageRepository storage;
  late CallerDependencies dependencies;
  late CallerCubit caller;

  void setInstalledVersion(String version) => PackageInfo.setMockInitialValues(
    appName: 'Vialer',
    packageName: 'com.voipgrid.vialer',
    version: version,
    buildNumber: '1',
    buildSignature: '',
  );

  Future<void> setUpWith({bool voip = false}) async {
    storage = await registerInMemoryStorage(
      user: TestFactory.user(
        appAccount: voip ? TestFactory.appAccount() : null,
      ),
    );
    dependencies = CallerDependencies()..register();
    final buildInfo = MockBuildInfoRepository();
    registerMock<BuildInfoRepository>(buildInfo);
    when(
      buildInfo.getBuildInfo(
        mergeRequestNumber: anyNamed('mergeRequestNumber'),
        branch: anyNamed('branch'),
        tag: anyNamed('tag'),
      ),
    ).thenAnswer(
      (_) async => const BuildInfo(
        version: '8.0.0',
        packageName: 'com.voipgrid.vialer',
        isProduction: true,
      ),
    );
    caller = CallerCubit();
  }

  setUp(() => setInstalledVersion('8.0.0'));

  group('without VoIP', () {
    setUp(setUpWith);
    tearDown(() => caller.close());

    test('is not updated on a fresh install', () async {
      final cubit = AppUpdateCheckerCubit(caller);
      await pumpEventQueue();

      expect(cubit.state, const AppWasNotUpdated());
      expect(storage.lastInstalledVersion, '8.0.0');

      await cubit.close();
    });

    test('shows the new version after an update was installed', () async {
      storage.lastInstalledVersion = '7.9.0';

      final cubit = AppUpdateCheckerCubit(caller);
      await pumpEventQueue();

      expect(cubit.state, const NewUpdateWasInstalled('8.0.0'));
      expect(storage.lastInstalledVersion, '8.0.0');

      await cubit.close();
    });

    test('is not updated when the version did not change', () async {
      storage.lastInstalledVersion = '8.0.0';

      final cubit = AppUpdateCheckerCubit(caller);
      await pumpEventQueue();

      expect(cubit.state, const AppWasNotUpdated());

      await cubit.close();
    });

    test('only shows the update once', () async {
      storage.lastInstalledVersion = '7.9.0';
      final cubit = AppUpdateCheckerCubit(caller);
      await pumpEventQueue();

      await cubit.check();

      expect(cubit.state, const AppWasNotUpdated());

      await cubit.close();
    });

    test('does not check during a call', () async {
      storage.lastInstalledVersion = '7.9.0';
      // ignore: invalid_use_of_protected_member
      caller.emit(const PreparingCall());

      final cubit = AppUpdateCheckerCubit(caller);
      await pumpEventQueue();

      expect(cubit.state, const AppWasNotUpdated());
      expect(storage.lastInstalledVersion, '7.9.0');

      await cubit.close();
    });

    test('checks again once the call has ended', () async {
      storage.lastInstalledVersion = '7.9.0';
      // ignore: invalid_use_of_protected_member
      caller.emit(const PreparingCall());
      final cubit = AppUpdateCheckerCubit(caller);
      await pumpEventQueue();

      // ignore: invalid_use_of_protected_member
      caller.emit(const CanCall());
      await cubit.check();

      expect(cubit.state, const NewUpdateWasInstalled('8.0.0'));

      await cubit.close();
    });

    test('completing a flexible update is a no-op off Android', () async {
      final cubit = AppUpdateCheckerCubit(caller);
      await pumpEventQueue();

      expect(cubit.completeFlexibleUpdate, returnsNormally);

      await cubit.close();
    });
  });

  group('with VoIP', () {
    testWidgets('waits for the call state to settle once VoIP started', (
      tester,
    ) async {
      await tester.runAsync(() => setUpWith(voip: true));
      storage.lastInstalledVersion = '7.9.0';
      when(dependencies.voip.hasStarted).thenAnswer((_) async => true);

      final cubit = AppUpdateCheckerCubit(caller);
      await tester.pump(const Duration(milliseconds: 1400));

      expect(cubit.state, const AppWasNotUpdated());

      await tester.pump(const Duration(milliseconds: 100));

      expect(cubit.state, const NewUpdateWasInstalled('8.0.0'));

      await cubit.close();
      await caller.close();
    });

    test('checks immediately when VoIP has not started', () async {
      await setUpWith(voip: true);
      storage.lastInstalledVersion = '7.9.0';
      when(dependencies.voip.hasStarted).thenAnswer((_) async => false);

      final cubit = AppUpdateCheckerCubit(caller);
      await pumpEventQueue();

      expect(cubit.state, const NewUpdateWasInstalled('8.0.0'));

      await cubit.close();
      await caller.close();
    });
  });
}
