import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/about_the_app.dart';
import 'package:vialer/presentation/features/settings/pages/settings.dart';
import 'package:vialer/presentation/features/settings/widgets/rate_limited_snackbar_label.dart';
import 'package:vialer/presentation/shared/controllers/user_availability_status_builder/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../settings_test_helpers.dart';

void main() {
  late MockEnvRepository env;
  late StreamController<SettingsState> states;

  setUp(() {
    registerEventBus();
    env = MockEnvRepository();
    registerMock<EnvRepository>(env);
    when(env.isProduction).thenReturn(true);
    states = StreamController<SettingsState>.broadcast();
    addTearDown(states.close);
  });

  Future<User> pumpPage(WidgetTester tester, {User? user}) async {
    useTallScreen(tester);
    final storedUser = await registerUserWithSettings(
      user: user ?? TestFactory.user(firstName: 'Jan', lastName: 'Jansen'),
    );
    final availability = MockUserAvailabilityStatusCubit();
    when(availability.state).thenReturn(
      const UserAvailabilityStatusState(UserAvailabilityStatus.online),
    );
    when(availability.stream).thenAnswer((_) => const Stream.empty());
    await tester.pumpSettingsWidget(
      BlocProvider<UserAvailabilityStatusCubit>.value(
        value: availability,
        child: SettingsPage(navigatorKey: GlobalKey<NavigatorState>()),
      ),
      mockSettingsCubit(SettingsState(user: storedUser), states: states.stream),
      wrapInScaffold: false,
    );
    return storedUser;
  }

  testWidgets('links to the sub pages', (tester) async {
    await pumpPage(tester);

    expect(find.text('App preferences'), findsOneWidget);
    expect(find.text('Jan Jansen'), findsNWidgets(2));
    expect(find.text('About the app'), findsOneWidget);
  });

  testWidgets('hides the client page without client permissions', (
    tester,
  ) async {
    await pumpPage(
      tester,
      user: TestFactory.user(client: TestFactory.client(name: 'Acme')),
    );

    expect(find.text('Acme'), findsNothing);
  });

  testWidgets('links to the client page with client permissions', (
    tester,
  ) async {
    await pumpPage(
      tester,
      user: TestFactory.user(
        client: TestFactory.client(name: 'Acme'),
        permissions: {Permission.canViewStats},
      ),
    );

    expect(find.text('Acme'), findsOneWidget);
  });

  testWidgets('hides the system page in production', (tester) async {
    await pumpPage(tester);

    expect(find.text('System'), findsNothing);
  });

  testWidgets('links to the system page outside production', (tester) async {
    when(env.isProduction).thenReturn(false);

    await pumpPage(tester);

    expect(find.text('System'), findsOneWidget);
  });

  testWidgets('opens a sub page', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('About the app'));
    await tester.pumpAndSettle();

    expect(find.byType(AboutTheAppSubPage), findsOneWidget);
  });

  testWidgets('warns when changes are rate limited', (tester) async {
    final user = await pumpPage(tester);

    states.add(SettingsState(user: user, isRateLimited: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(RateLimitedSnackbarLabel), findsOneWidget);
    // Removes the snackbar's countdown.
    await tester.pumpWidget(const SizedBox());
  });
}
