import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/colltact_tab.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/appearance.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/metrics/identify_for_tracking.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;
  late MockPermissionRepository permissions;
  late StorageRepository storage;
  late User user;

  setUp(() async {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.granted);
    registerMock<ContactRepository>(MockContactRepository());
    user = TestFactory.user(
      client: TestFactory.client(
        outgoingNumbers: [
          TestFactory.outgoingNumber(),
          TestFactory.outgoingNumber(),
        ],
        enabledModules: [Module.callRecording],
      ),
    );
    storage = await registerInMemoryStorage(user: user);
  });

  Future<Map<String, dynamic>> identify() async {
    unawaited(IdentifyForTrackingUseCase()());
    await pumpEventQueue();

    final captured = verify(metrics.identify(captureAny, captureAny)).captured;
    expect((captured.first as User).uuid, user.uuid);
    return captured.last as Map<String, dynamic>;
  }

  test('identifies the user with the client and app state', () async {
    storage
      ..isUsingScreenReader = true
      ..grantedVoipgridPermissions = ['cdr.view_record']
      ..colleagues = [
        TestFactory.colleague(),
        TestFactory.colleague(),
        TestFactory.unconnectedVoipAccount(),
      ]
      ..currentColltactTab = ColltactTab.colleagues
      ..doNotShowOutgoingNumberSelector = true;

    final properties = await identify();

    expect(properties, containsPair('is-using-screen-reader', true));
    expect(properties, containsPair('client-uuid', user.client.uuid));
    expect(properties, containsPair('outgoing-numbers-amount', 2));
    expect(properties, containsPair('module-call-recording', true));
    expect(
      properties,
      containsPair('module-transcribe-call-recordings', false),
    );
    expect(
      properties,
      containsPair('voipgrid-permission-cdr.view_record', true),
    );
    expect(properties, containsPair('number_of_colleagues', 2));
    expect(properties, containsPair('number_of_unconnected_voip_accounts', 1));
    expect(properties, containsPair('colltact-tab', 'colleagues'));
    expect(
      properties,
      containsPair('do-not-show-outgoing-number-prompt', true),
    );
  });

  test('includes only the yes or no settings the user changed', () async {
    await user.settings.change(AppSetting.showClientCalls, true);
    await user.settings.change(CallSetting.useVoip, false);
    await user.settings.change(
      CallSetting.mobileNumber,
      TestFactory.mobileNumber,
    );

    final properties = await identify();

    expect(properties, containsPair('app-setting-show-client-calls', true));
    expect(properties, containsPair('call-setting-use-voip', false));
    expect(properties.keys, isNot(contains('call-setting-mobile-number')));
    expect(properties.keys, isNot(contains('app-setting-remote-logging')));
  });

  test('includes the appearance the user chose', () async {
    await user.settings.change(AppSetting.appearance, Appearance.dark);

    final properties = await identify();

    expect(properties, containsPair('app-setting-appearance', 'dark'));
  });

  test('falls back to the system appearance in light mode', () async {
    final properties = await identify();

    expect(properties, containsPair('is-system-dark-mode', false));
    expect(properties, containsPair('app-setting-appearance', 'system'));
  });

  test('includes the status of every operating system permission', () async {
    when(
      permissions.getPermissionStatus(Permission.ignoreBatteryOptimizations),
    ).thenAnswer((_) async => PermissionStatus.permanentlyDenied);

    final properties = await identify();

    expect(properties, containsPair('permission-microphone', 'granted'));
    expect(
      properties,
      containsPair(
        'permission-ignore-battery-optimizations',
        'permanently-denied',
      ),
    );
    expect(
      properties.keys.where((key) => key.startsWith('permission-')),
      hasLength(Permission.values.length),
    );
  });

  test('leaves out state that was never stored', () async {
    final properties = await identify();

    expect(properties, containsPair('number_of_colleagues', 0));
    expect(properties.keys, isNot(contains('colltact-tab')));
    expect(
      properties.keys,
      isNot(contains('do-not-show-outgoing-number-prompt')),
    );
    expect(
      properties.keys.where((key) => key.startsWith('voipgrid-permission-')),
      isEmpty,
    );
  });

  testWidgets('waits for the identity to settle before finishing', (
    tester,
  ) async {
    var finished = false;
    unawaited(IdentifyForTrackingUseCase()().then((_) => finished = true));

    await tester.pump(const Duration(seconds: 1));
    expect(finished, isFalse);

    await tester.pump(const Duration(seconds: 1));
    expect(finished, isTrue);
  });
}
