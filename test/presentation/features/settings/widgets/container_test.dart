import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/widgets/container.dart';

import '../settings_test_helpers.dart';

void main() {
  late User user;
  late StreamController<SettingsState> states;
  late MockSettingsCubit cubit;

  setUp(() async {
    user = await registerUserWithSettings();
    states = StreamController<SettingsState>.broadcast();
    addTearDown(states.close);
    cubit = mockSettingsCubit(
      SettingsState(user: user),
      states: states.stream,
    );
  });

  Future<void> pumpContainer(WidgetTester tester) async {
    await tester.pumpSettingsWidget(
      SettingsPageContainer(
        scaffoldMessengerKey: GlobalKey<ScaffoldMessengerState>(),
        navigatorKey: GlobalKey<NavigatorState>(),
        child: const Text('Content'),
      ),
      cubit,
      wrapInScaffold: false,
    );
  }

  Future<void> emit(WidgetTester tester, SettingsState state) async {
    states.add(state);
    await tester.pump();
    // Lets the bottom sheet animate in or out.
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('shows the content', (tester) async {
    await pumpContainer(tester);

    expect(find.text('Content'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('shows progress while applying changes', (tester) async {
    await pumpContainer(tester);

    await emit(tester, SettingsState(user: user, isApplyingChanges: true));

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('hides the progress once the changes are applied', (
    tester,
  ) async {
    await pumpContainer(tester);

    await emit(tester, SettingsState(user: user, isApplyingChanges: true));
    await emit(tester, SettingsState(user: user));

    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('does not show progress when only rate limited', (
    tester,
  ) async {
    await pumpContainer(tester);

    await emit(tester, SettingsState(user: user, isRateLimited: true));

    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
