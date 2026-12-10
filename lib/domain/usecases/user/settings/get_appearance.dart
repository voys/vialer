import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/appearance.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/domain/usecases/use_case.dart';

import '../../../../dependency_locator.dart';

/// Read from storage directly, because the appearance applies before a user
/// has logged in too.
class GetAppearance extends UseCase {
  final _settingsRepository = dependencyLocator<SettingsRepository>();

  Appearance call() => _settingsRepository.get(AppSetting.appearance);
}
