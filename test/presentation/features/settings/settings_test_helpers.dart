import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/brand.dart';
import 'package:vialer/data/models/user/settings/settings.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/user/settings/change_setting.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/shared/controllers/user_availability_status_builder/cubit.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import '../../../utils/widget_test_wrapper.dart';
import 'settings_test_helpers.mocks.dart';

export 'settings_test_helpers.mocks.dart';

/// Stores [user] as the logged-in user together with [settings], so both
/// `GetLoggedInUserUseCase` and `user.settings` work.
@GenerateNiceMocks([
  MockSpec<SettingsCubit>(),
  MockSpec<UserAvailabilityStatusCubit>(),
])
Future<User> registerUserWithSettings({
  User? user,
  Settings settings = const {},
}) async {
  user ??= TestFactory.user();
  await registerInMemoryStorage(user: user);
  final repository = dependencyLocator<SettingsRepository>();
  for (final MapEntry(:key, :value) in settings.entries) {
    await repository.change(key, value);
  }
  return user;
}

/// A [SettingsCubit] that starts in [state] and then emits [states], and
/// accepts every setting change.
MockSettingsCubit mockSettingsCubit(
  SettingsState state, {
  Stream<SettingsState> states = const Stream.empty(),
}) {
  final cubit = MockSettingsCubit();
  when(cubit.state).thenReturn(state);
  when(cubit.stream).thenAnswer((_) => states);
  when(
    cubit.canChangeRemoteSettings(any),
  ).thenAnswer((_) async => true);
  when(
    cubit.changeSetting<Object>(any, any),
  ).thenAnswer((_) async => SettingChangeResult.changed);
  when(
    cubit.changeSetting<bool>(any, any),
  ).thenAnswer((_) async => SettingChangeResult.changed);
  when(
    cubit.changeSettings(any),
  ).thenAnswer((_) async => [SettingChangeResult.changed]);
  return cubit;
}

extension SettingsWidgetTesting on WidgetTester {
  /// Pumps [widget] with [cubit] provided above it.
  Future<BuildContext> pumpSettingsWidget(
    Widget widget,
    SettingsCubit cubit, {
    Brand? brand,
    bool wrapInScaffold = true,
  }) => pumpLocalizedWidget(
    BlocProvider<SettingsCubit>.value(value: cubit, child: widget),
    brand: brand,
    wrapInScaffold: wrapInScaffold,
  );
}

/// Makes [child] behave as on iOS. The brand theme fixes the platform once it
/// is created, so overriding the default target platform is not enough.
Widget onIOS(Widget child) => Builder(
  builder: (context) => Theme(
    data: Theme.of(context).copyWith(platform: TargetPlatform.iOS),
    child: child,
  ),
);

/// Makes the screen tall enough for every tile of a settings list to be built.
void useTallScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(800, 4000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
