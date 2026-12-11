import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/in_app_updates/check_app_updates.dart';

import '../user/pigeon_host_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // In-app updates only exist on Android, which the host running tests is not.
  test('reports no update outside Android without checking', () async {
    final checks = mockPigeonHostApi('AppUpdates.check');

    expect(await CheckAppUpdatesUseCase()(), isFalse);
    expect(checks, isEmpty);
  });
}
