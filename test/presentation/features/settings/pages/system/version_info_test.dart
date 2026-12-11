import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/system/version_info.dart';
import 'package:vialer/version_info.vialer.dart';

import '../../settings_test_helpers.dart';

void main() {
  testWidgets('lists the versions of the libraries', (tester) async {
    final user = await registerUserWithSettings();
    await tester.pumpSettingsWidget(
      const VersionInfoSubPage(),
      mockSettingsCubit(SettingsState(user: user)),
      wrapInScaffold: false,
    );

    expect(find.text('Version Info'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text(vialerVersionInfo.flutterPhoneLib), findsWidgets);
    expect(find.text('Android Phone Lib'), findsOneWidget);
    expect(find.text('iOS Phone Lib'), findsOneWidget);
  });
}
