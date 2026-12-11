import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/controllers/notice/cubit.dart';
import 'package:vialer/presentation/shared/widgets/notice/widget.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../../controllers/caller/caller_dependencies.dart';

void main() {
  late MockPermissionRepository permissions;
  late CallerCubit caller;

  setUp(() async {
    await registerInMemoryStorage(
      user: TestFactory.user(appAccount: TestFactory.appAccount()),
    );
    registerEventBus();
    final dependencies = CallerDependencies()..register();
    permissions = dependencies.permissions;
    // A granted phone permission (re)initializes the caller, which is
    // covered by the cubit tests and keeps a widget test from finishing.
    when(
      permissions.requestPermission(any),
    ).thenAnswer((_) async => PermissionStatus.denied);
    caller = CallerCubit();
  });

  tearDown(() => caller.close());

  Future<NoticeCubit> pumpNotice(WidgetTester tester) async {
    await tester.pumpLocalizedWidget(
      BlocProvider<CallerCubit>.value(
        value: caller,
        child: const Notice(child: Text('child')),
      ),
    );
    await tester.pumpAndSettle();

    return tester.element(find.text('child')).read<NoticeCubit>();
  }

  Future<void> show(
    WidgetTester tester,
    NoticeCubit cubit,
    NoticeState state,
  ) async {
    // ignore: invalid_use_of_protected_member
    cubit.emit(state);
    await tester.pump();
    await tester.pump();
  }

  final appName = TestFactory.brand().appName;

  testWidgets('shows only its child without a notice', (tester) async {
    await pumpNotice(tester);

    expect(find.text('child'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  group('permission notices', () {
    for (final (state, title, content, permission) in [
      (
        const NoticeState.phonePermissionDeniedNotice(),
        'No Phone permission',
        'Without the Phone permission, you cannot make calls.',
        Permission.phone,
      ),
      (
        const NoticeState.microphonePermissionDeniedNotice(),
        'No Microphone permission',
        "Without access to the microphone, you don't hear audio",
        Permission.microphone,
      ),
      (
        const NoticeState.bluetoothConnectPermissionDeniedNotice(),
        'No Bluetooth permission',
        'Without bluetooth permission, $appName will not be able',
        Permission.bluetooth,
      ),
      (
        const NoticeState.notificationsPermissionDeniedNotice(),
        'No Notifications permission',
        'Without notifications permission, you might miss',
        Permission.notifications,
      ),
      (
        const NoticeState.ignoreBatteryOptimizationsPermissionDeniedNotice(),
        'Battery Optimization',
        'This application will no longer be restricted by Android battery',
        Permission.ignoreBatteryOptimizations,
      ),
    ]) {
      testWidgets('explain ${state.runtimeType}', (tester) async {
        final cubit = await pumpNotice(tester);

        await show(tester, cubit, state);

        expect(find.text(title), findsOneWidget);
        expect(find.textContaining(content), findsOneWidget);
      });

      testWidgets('request ${permission.name} for ${state.runtimeType}', (
        tester,
      ) async {
        final cubit = await pumpNotice(tester);
        await show(tester, cubit, state);

        await tester.tap(
          find.textContaining(RegExp('give permission', caseSensitive: false)),
        );
        await tester.pump();

        verify(permissions.requestPermission(permission)).called(1);
      });
    }

    testWidgets('request phone and microphone together', (tester) async {
      final cubit = await pumpNotice(tester);
      await show(
        tester,
        cubit,
        const NoticeState.phoneAndMicrophonePermissionDeniedNotice(),
      );

      expect(find.text('Missing permissions'), findsOneWidget);

      await tester.tap(
        find.textContaining(RegExp('give permission', caseSensitive: false)),
      );
      await tester.pump();

      verify(permissions.requestPermission(Permission.phone)).called(1);
      verify(permissions.requestPermission(Permission.microphone)).called(1);
    });
  });

  testWidgets('hides the notice when closed', (tester) async {
    final cubit = await pumpNotice(tester);
    await show(
      tester,
      cubit,
      const NoticeState.microphonePermissionDeniedNotice(),
    );

    await tester.tap(
      find.textContaining(RegExp('close', caseSensitive: false)),
    );
    await tester.pump();

    expect(cubit.state, const NoticeDismissed());
    expect(find.text('No Microphone permission'), findsNothing);
  });

  group('without an app account', () {
    testWidgets('offers to select one when allowed', (tester) async {
      final cubit = await pumpNotice(tester);

      await show(
        tester,
        cubit,
        const NoticeState.noAppAccountNotice(
          hasPermissionToChangeAppAccount: true,
        ),
      );

      expect(find.text('Unable to receive calls'), findsOneWidget);
      expect(
        find.text('Please select an app account to receive calls in $appName.'),
        findsOneWidget,
      );
      expect(
        find.textContaining(RegExp('select account', caseSensitive: false)),
        findsOneWidget,
      );
      expect(
        find.textContaining(RegExp('give permission', caseSensitive: false)),
        findsNothing,
      );
    });

    testWidgets('points to the administrator when not allowed', (
      tester,
    ) async {
      final cubit = await pumpNotice(tester);

      await show(
        tester,
        cubit,
        const NoticeState.noAppAccountNotice(
          hasPermissionToChangeAppAccount: false,
        ),
      );

      expect(
        find.textContaining('please contact your administrator'),
        findsOneWidget,
      );
      expect(
        find.textContaining(RegExp('select account', caseSensitive: false)),
        findsNothing,
      );
    });
  });

  testWidgets('explains missing Google Play Services without actions to fix '
      'it', (tester) async {
    final cubit = await pumpNotice(tester);

    await show(tester, cubit, const NoticeState.noGooglePlayServices());

    expect(
      find.textContaining('does not support Google Play Services'),
      findsOneWidget,
    );
    expect(find.byType(TextButton), findsOneWidget);
  });

  testWidgets('checks again when the app resumes', (tester) async {
    final cubit = await pumpNotice(tester);
    when(
      permissions.getPermissionStatus(Permission.microphone),
    ).thenAnswer((_) async => PermissionStatus.denied);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(cubit.state, const MicrophonePermissionDeniedNotice());
    expect(find.text('No Microphone permission'), findsOneWidget);
  });
}
