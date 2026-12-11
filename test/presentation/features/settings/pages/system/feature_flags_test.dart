import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/feature/feature.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/system/feature_flags.dart';

import '../../../../../mocks.dart';
import '../../../../../utils/dependency_locator.dart';
import '../../settings_test_helpers.dart';

void main() {
  testWidgets('lists every feature flag', (tester) async {
    final env = MockEnvRepository();
    registerMock<EnvRepository>(env);
    when(env.isFeatureFlagEnabled(any)).thenReturn(true);
    final user = await registerUserWithSettings();

    await tester.pumpSettingsWidget(
      const FeatureFlagsSubPage(),
      mockSettingsCubit(SettingsState(user: user)),
      wrapInScaffold: false,
    );

    expect(find.text('Feature flags'), findsOneWidget);
    expect(find.text('Placeholder'), findsNWidgets(Feature.values.length));
  });
}
