import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart'
    as permission_handler;
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('maps permissions to the plugin', () {
    final permissions = {
      Permission.phone: permission_handler.Permission.phone,
      Permission.contacts: permission_handler.Permission.contacts,
      Permission.microphone: permission_handler.Permission.microphone,
      Permission.bluetooth: permission_handler.Permission.bluetoothConnect,
      Permission.ignoreBatteryOptimizations:
          permission_handler.Permission.ignoreBatteryOptimizations,
      Permission.notifications: permission_handler.Permission.notification,
    };

    for (final MapEntry(key: permission, value: plugin)
        in permissions.entries) {
      test('$permission', () {
        expect(permission.toThirdPartyEntity(), plugin);
      });
    }
  });

  group('maps plugin statuses to the domain', () {
    final statuses = {
      permission_handler.PermissionStatus.granted: PermissionStatus.granted,
      permission_handler.PermissionStatus.limited: PermissionStatus.limited,
      permission_handler.PermissionStatus.provisional: PermissionStatus.granted,
      permission_handler.PermissionStatus.denied: PermissionStatus.denied,
      permission_handler.PermissionStatus.permanentlyDenied:
          PermissionStatus.permanentlyDenied,
      permission_handler.PermissionStatus.restricted:
          PermissionStatus.restricted,
    };

    for (final MapEntry(key: plugin, value: status) in statuses.entries) {
      test('$plugin', () {
        expect(plugin.toDomainEntity(), status);
      });
    }
  });

  group('with the plugin', () {
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    late List<MethodCall> calls;

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'checkPermissionStatus' => 4,
              'requestPermissions' => {
                (call.arguments as List).single as int: 0,
              },
              'openAppSettings' => true,
              _ => null,
            };
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    test('gets the status of the mapped permission', () async {
      final status = await PermissionRepository().getPermissionStatus(
        Permission.microphone,
      );

      expect(status, PermissionStatus.permanentlyDenied);
      expect(
        calls.single.arguments,
        permission_handler.Permission.microphone.value,
      );
    });

    test('requests the mapped permission', () async {
      final status = await PermissionRepository().requestPermission(
        Permission.contacts,
      );

      expect(status, PermissionStatus.denied);
      expect(calls.single.arguments, [
        permission_handler.Permission.contacts.value,
      ]);
    });

    test('opens the app settings', () async {
      expect(await PermissionRepository().openAppSettings(), isTrue);
      expect(calls.single.method, 'openAppSettings');
    });
  });
}
