import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';

void main() {
  test('toShortString is the permission name', () {
    for (final permission in Permission.values) {
      expect(permission.toShortString(), permission.name);
    }
  });

  group('PermissionStatus', () {
    test('granted and limited count as granted', () {
      for (final status in PermissionStatus.values) {
        final expected =
            status == PermissionStatus.granted ||
            status == PermissionStatus.limited;

        expect(status.wasGranted, expected, reason: '$status');
        expect(status.wasDenied, !expected, reason: '$status');
      }
    });
  });
}
