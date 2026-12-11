import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/user/settings/disable_advanced_voip_logging.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'change_setting_dependencies.dart';

void main() {
  late MockVoipRepository voip;
  late MockMetricsRepository metrics;

  setUp(() {
    registerChangeSettingDependencies();
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  test('disables advanced voip logging without tracking it', () async {
    final user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    await user.settings.change(AppSetting.enableAdvancedVoipLogging, true);

    await DisableAdvancedVoipLogging()();

    expect(user.settings.get(AppSetting.enableAdvancedVoipLogging), false);
    verify(voip.refreshPreferences(any));
    verifyNever(metrics.trackSettingChange<Object>(any, any));
  });

  test('does nothing without a logged-in user', () async {
    final storage = await registerInMemoryStorage();

    await DisableAdvancedVoipLogging()();

    expect(storage.user, isNull);
    verifyNever(voip.refreshPreferences(any));
  });
}
