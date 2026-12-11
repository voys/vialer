import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vialer/domain/usecases/in_app_updates/get_did_app_update_to_new_version.dart';

import '../../../utils/dependency_locator.dart';

void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'Vialer',
      packageName: 'com.voipgrid.vialer',
      version: '7.80.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  test('is false for a new install', () async {
    final storage = await registerInMemoryStorage();

    expect(await GetDidAppUpdateToNewVersionUseCase()(), isFalse);
    expect(storage.lastInstalledVersion, '7.80.0');
  });

  test('is false when the version did not change', () async {
    await registerInMemoryStorage(
      values: {'last_installed_version': '7.80.0'},
    );

    expect(await GetDidAppUpdateToNewVersionUseCase()(), isFalse);
  });

  test('is true once after an update', () async {
    final storage = await registerInMemoryStorage(
      values: {'last_installed_version': '7.79.1'},
    );

    expect(await GetDidAppUpdateToNewVersionUseCase()(), isTrue);
    expect(storage.lastInstalledVersion, '7.80.0');
    expect(await GetDidAppUpdateToNewVersionUseCase()(), isFalse);
  });
}
