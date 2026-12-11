import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/presentation/shared/widgets/connectivity_checker.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  late MockConnectivityRepository connectivity;
  late StreamController<ConnectivityType> statusStream;

  setUp(() {
    statusStream = StreamController<ConnectivityType>.broadcast();
    connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(connectivity.statusStream).thenAnswer((_) => statusStream.stream);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.wifi);
  });

  tearDown(() => statusStream.close());

  Future<ConnectivityCheckerCubit> pumpChecker(WidgetTester tester) async {
    await tester.pumpLocalizedWidget(
      ConnectivityChecker.create(child: const Text('child')),
    );
    await tester.pump();

    return tester.element(find.text('child')).read<ConnectivityCheckerCubit>();
  }

  testWidgets('provides the connectivity to its child', (tester) async {
    final cubit = await pumpChecker(tester);

    expect(find.text('child'), findsOneWidget);
    expect(cubit.state, const Connected());
  });

  testWidgets('checks again when the app resumes', (tester) async {
    final cubit = await pumpChecker(tester);

    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.none);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(cubit.state, const Disconnected());
  });

  testWidgets('does not check again on other lifecycle changes', (
    tester,
  ) async {
    final cubit = await pumpChecker(tester);

    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.none);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    expect(cubit.state, const Connected());
  });
}
