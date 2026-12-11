import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vialer/data/models/user/info/build_info.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockEnvRepository env;

  void mockPackageInfo(String version) => PackageInfo.setMockInitialValues(
    appName: 'Vialer',
    packageName: 'com.voipgrid.vialer',
    version: version,
    buildNumber: '1234',
    buildSignature: '',
  );

  setUp(() {
    env = MockEnvRepository();
    registerMock<EnvRepository>(env);
  });

  test('combines the package info with the build details', () async {
    mockPackageInfo('7.1.0');
    when(env.isProduction).thenReturn(true);

    final info = await BuildInfoRepository().getBuildInfo(
      mergeRequestNumber: '42',
      branch: 'feature',
      tag: 'v7.1.0',
    );

    expect(
      info,
      const BuildInfo(
        version: '7.1.0',
        buildNumber: '1234',
        packageName: 'com.voipgrid.vialer',
        isProduction: true,
        mergeRequestNumber: '42',
        branchName: 'feature',
        tag: 'v7.1.0',
      ),
    );
  });

  for (final version in ['7.1.0-beta.3', '7.1.0.1234', '7.1.0']) {
    test('keeps only the first three parts of $version', () async {
      mockPackageInfo(version);

      final info = await BuildInfoRepository().getBuildInfo();

      expect(info.version, '7.1.0');
    });
  }

  test('keeps a version with fewer parts', () async {
    mockPackageInfo('7.1');

    expect((await BuildInfoRepository().getBuildInfo()).version, '7.1');
  });

  test('turns empty build details into null', () async {
    mockPackageInfo('7.1.0');

    final info = await BuildInfoRepository().getBuildInfo(
      mergeRequestNumber: '',
      branch: '',
      tag: '',
    );

    expect(info.mergeRequestNumber, isNull);
    expect(info.branchName, isNull);
    expect(info.tag, isNull);
    expect(info.isProduction, isFalse);
  });
}
