import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/authentication/user_logged_in.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/domain/usecases/authentication/user_was_logged_out.dart';
import 'package:vialer/presentation/features/relations/widgets/widget.dart';
import 'package:vialer/presentation/shared/controllers/connectivity_checker/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../call/fakes.dart';

void main() {
  late MockResgate resgate;
  late EventBus eventBus;
  late FakeConnectivityCheckerCubit connectivity;

  setUp(() {
    resgate = MockResgate();
    registerMock<Resgate>(resgate);
    eventBus = registerEventBus();
    connectivity = FakeConnectivityCheckerCubit();
  });

  tearDown(() async {
    await connectivity.close();
    await eventBus.close();
  });

  Future<void> pumpManager(WidgetTester tester) => tester.pumpWidget(
    BlocProvider<ConnectivityCheckerCubit>.value(
      value: connectivity,
      child: ResgateManager.connect(const SizedBox()),
    ),
  );

  /// Events and states are delivered asynchronously.
  Future<void> settle(WidgetTester tester) => tester.pump();

  testWidgets('connects when built', (tester) async {
    await pumpManager(tester);

    verify(resgate.connect()).called(1);
    verifyNever(resgate.disconnect());
  });

  testWidgets('disconnects when removed', (tester) async {
    await pumpManager(tester);
    clearInteractions(resgate);

    await tester.pumpWidget(const SizedBox());

    verify(resgate.disconnect()).called(1);
  });

  testWidgets('shows its child', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: BlocProvider<ConnectivityCheckerCubit>.value(
          value: connectivity,
          child: ResgateManager.connect(const Text('child')),
        ),
      ),
    );

    expect(find.text('child'), findsOneWidget);
  });

  group('app lifecycle', () {
    testWidgets('disconnects when the app is paused', (tester) async {
      await pumpManager(tester);
      clearInteractions(resgate);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      verify(resgate.disconnect()).called(1);
      verifyNever(resgate.connect());

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('reconnects when the app is resumed', (tester) async {
      await pumpManager(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      clearInteractions(resgate);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      verify(resgate.connect()).called(1);
      verifyNever(resgate.disconnect());
    });

    testWidgets('ignores the app becoming inactive', (tester) async {
      await pumpManager(tester);
      clearInteractions(resgate);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);

      verifyZeroInteractions(resgate);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  });

  group('connectivity', () {
    testWidgets('disconnects when the connection is lost', (tester) async {
      await pumpManager(tester);
      clearInteractions(resgate);

      connectivity.push(const Disconnected());
      await settle(tester);

      verify(resgate.disconnect()).called(1);
    });

    testWidgets('reconnects when the connection is back', (tester) async {
      await pumpManager(tester);
      connectivity.push(const Disconnected());
      await settle(tester);
      clearInteractions(resgate);

      connectivity.push(const Connected());
      await settle(tester);

      verify(resgate.connect()).called(1);
    });
  });

  group('events', () {
    testWidgets('connects when a user logs in', (tester) async {
      await pumpManager(tester);
      clearInteractions(resgate);

      eventBus.broadcast(UserLoggedIn(user: TestFactory.user()));
      await settle(tester);

      verify(resgate.connect()).called(1);
    });

    testWidgets('disconnects when the user is logged out', (tester) async {
      await pumpManager(tester);
      clearInteractions(resgate);

      eventBus.broadcast(const UserWasLoggedOutEvent());
      await settle(tester);

      verify(resgate.disconnect()).called(1);
    });
  });
}
