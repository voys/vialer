import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/in_app_updates/complete_flexible_update.dart';

import '../user/pigeon_host_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // In-app updates only exist on Android, which the host running tests is not.
  test('does nothing outside Android', () async {
    final completions = mockPigeonHostApi(
      'AppUpdates.completeAndroidFlexibleUpdate',
    );

    await CompleteFlexibleUpdateUseCase()();

    expect(completions, isEmpty);
  });
}
