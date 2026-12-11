import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/domain/usecases/user/get_build_info.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('gets the build info for the build environment', () async {
    final env = MockEnvRepository();
    registerMock<EnvRepository>(env);
    when(env.mergeRequest).thenReturn('123');
    when(env.branch).thenReturn('feature');
    when(env.tag).thenReturn('v1.0.0');
    final repository = MockBuildInfoRepository();
    registerMock<BuildInfoRepository>(repository);
    final buildInfo = TestFactory.buildInfo();
    when(
      repository.getBuildInfo(
        mergeRequestNumber: '123',
        branch: 'feature',
        tag: 'v1.0.0',
      ),
    ).thenAnswer((_) async => buildInfo);

    expect(await GetBuildInfoUseCase()(), buildInfo);
  });
}
