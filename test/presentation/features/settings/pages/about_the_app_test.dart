import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/user/brand.dart';
import 'package:vialer/data/models/user/info/build_info.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/about_the_app.dart';
import 'package:vialer/presentation/features/settings/widgets/support_button.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/build_info.dart';

import '../../../../test_factory.dart';
import '../settings_test_helpers.dart';

void main() {
  Future<void> pumpPage(
    WidgetTester tester, {
    BuildInfo? buildInfo,
    bool hasUnreadFeatureAnnouncements = false,
    Brand? brand,
  }) async {
    final user = await registerUserWithSettings();
    final cubit = mockSettingsCubit(
      SettingsState(
        user: user,
        buildInfo: buildInfo,
        hasUnreadFeatureAnnouncements: hasUnreadFeatureAnnouncements,
      ),
    );
    await tester.pumpSettingsWidget(
      const AboutTheAppSubPage(),
      cubit,
      brand: brand,
      wrapInScaffold: false,
    );
  }

  testWidgets('links to the updates and privacy policy', (tester) async {
    await pumpPage(tester);

    expect(find.text('About the app'), findsOneWidget);
    expect(find.text('UPDATES'), findsOneWidget);
    expect(find.text('PRIVACY POLICY'), findsOneWidget);
  });

  testWidgets('marks unread updates', (tester) async {
    await pumpPage(tester, hasUnreadFeatureAnnouncements: true);

    expect(find.byType(Badge), findsOneWidget);
  });

  testWidgets('does not mark updates that were read', (tester) async {
    await pumpPage(tester);

    expect(find.byType(Badge), findsNothing);
  });

  testWidgets('shows the build info once loaded', (tester) async {
    await pumpPage(
      tester,
      buildInfo: const BuildInfo(
        version: '7.1.0',
        packageName: 'com.voipgrid.vialer',
        isProduction: true,
      ),
    );

    expect(find.byType(BuildInfoTile), findsOneWidget);
    expect(find.text('VERSION 7.1.0'), findsOneWidget);
  });

  testWidgets('leaves out the build info while loading', (tester) async {
    await pumpPage(tester);

    expect(find.byType(BuildInfoTile), findsNothing);
  });

  testWidgets('offers support for a brand with a support page', (
    tester,
  ) async {
    await pumpPage(
      tester,
      brand: TestFactory.brand(supportUrl: TestFactory.url()),
    );

    expect(find.byType(SupportButton), findsOneWidget);
    expect(find.text('Support'), findsOneWidget);
  });

  testWidgets('hides support for a brand without a support page', (
    tester,
  ) async {
    await pumpPage(tester, brand: TestFactory.brand());

    expect(find.byType(SupportButton), findsNothing);
  });
}
