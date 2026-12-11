import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vialer/data/models/user/info/build_info.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/widgets/app_update_checker/release_notes_dialog.dart';
import 'package:vialer/presentation/shared/widgets/app_update_checker/widget.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../../controllers/caller/caller_dependencies.dart';

void main() {
  late StorageRepository storage;
  late CallerCubit caller;

  setUp(() async {
    PackageInfo.setMockInitialValues(
      appName: 'Vialer',
      packageName: 'com.voipgrid.vialer',
      version: '8.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    storage = await registerInMemoryStorage(user: TestFactory.user());
    CallerDependencies().register();
    final buildInfo = MockBuildInfoRepository();
    registerMock<BuildInfoRepository>(buildInfo);
    when(
      buildInfo.getBuildInfo(
        mergeRequestNumber: anyNamed('mergeRequestNumber'),
        branch: anyNamed('branch'),
        tag: anyNamed('tag'),
      ),
    ).thenAnswer(
      (_) async => const BuildInfo(
        version: '8.0.0',
        packageName: 'com.voipgrid.vialer',
        isProduction: true,
      ),
    );
    caller = CallerCubit();
  });

  tearDown(() => caller.close());

  Future<void> pumpChecker(WidgetTester tester) async {
    await tester.pumpLocalizedWidget(
      BlocProvider<CallerCubit>.value(
        value: caller,
        child: AppUpdateChecker.create(child: const Text('child')),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows its child', (tester) async {
    await pumpChecker(tester);

    expect(find.text('child'), findsOneWidget);
  });

  testWidgets('shows the release notes after an update was installed', (
    tester,
  ) async {
    storage.lastInstalledVersion = '7.9.0';

    await pumpChecker(tester);

    expect(find.byType(ReleaseNotesDialog), findsOneWidget);
    expect(find.text('Version 8.0.0'), findsOneWidget);
  });

  testWidgets('shows no release notes when the app was not updated', (
    tester,
  ) async {
    storage.lastInstalledVersion = '8.0.0';

    await pumpChecker(tester);

    expect(find.byType(ReleaseNotesDialog), findsNothing);
  });

  testWidgets('shows the release notes only once', (tester) async {
    storage.lastInstalledVersion = '7.9.0';
    await pumpChecker(tester);

    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byType(ReleaseNotesDialog), findsNothing);
  });
}
