import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/info/build_info.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/build_info.dart';

import '../../../../../utils/widget_test_wrapper.dart';
import '../../settings_test_helpers.dart';

void main() {
  late MockSettingsCubit cubit;

  const production = BuildInfo(
    version: '7.1.0',
    packageName: 'com.voipgrid.vialer',
    isProduction: true,
    buildNumber: '1234',
    branchName: 'main',
  );

  Future<void> pumpTile(
    WidgetTester tester,
    BuildInfo buildInfo, {
    bool showTroubleshooting = false,
  }) async {
    final user = await registerUserWithSettings(
      settings: {AppSetting.showTroubleshooting: showTroubleshooting},
    );
    cubit = mockSettingsCubit(SettingsState(user: user));
    await tester.pumpSettingsWidget(const SizedBox(), cubit);
    // Pushed so unlocking the troubleshooting settings has a page to close.
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider<SettingsCubit>.value(
            value: cubit,
            child: Scaffold(body: BuildInfoTile(buildInfo)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byType(BuildInfoTile));
      await tester.pump();
    }
  }

  group('version', () {
    testWidgets('only shows the version in production', (tester) async {
      await pumpTile(tester, production);

      expect(find.text('VERSION 7.1.0'), findsOneWidget);
      expect(find.textContaining('Build: ', findRichText: true), findsNothing);
    });

    testWidgets('only shows the version for a plain test build', (
      tester,
    ) async {
      await pumpTile(
        tester,
        const BuildInfo(
          version: '7.1.0',
          packageName: 'com.voipgrid.vialer',
          isProduction: false,
          buildNumber: '1234',
        ),
      );

      expect(find.text('VERSION 7.1.0'), findsOneWidget);
    });

    testWidgets('shows the build details for a test build', (tester) async {
      await pumpTile(
        tester,
        const BuildInfo(
          version: '7.1.0',
          packageName: 'com.voipgrid.vialer',
          isProduction: false,
          buildNumber: '1234',
          mergeRequestNumber: '42',
          branchName: 'feature',
          tag: 'v7.1.0',
        ),
      );

      expect(
        find.text(
          'Build: 1234 — MR: !42 — Branch: feature — Tag: v7.1.0',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('VERSION 7.1.0'), findsNothing);
    });

    testWidgets('leaves out missing build details', (tester) async {
      await pumpTile(
        tester,
        const BuildInfo(
          version: '7.1.0',
          packageName: 'com.voipgrid.vialer',
          isProduction: false,
          buildNumber: '1234',
          branchName: 'feature',
        ),
      );

      expect(
        find.text('Build: 1234 — Branch: feature', findRichText: true),
        findsOneWidget,
      );
    });
  });

  group('unlocking troubleshooting', () {
    testWidgets('says nothing for the first three taps', (tester) async {
      await pumpTile(tester, production);

      await tap(tester, 3);

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('counts down from the fourth tap', (tester) async {
      await pumpTile(tester, production);

      await tap(tester, 4);
      expect(find.textContaining('after 6 more taps'), findsOneWidget);

      await tap(tester, 5);
      expect(find.textContaining('after 1 more taps'), findsOneWidget);
      verifyNever(cubit.changeSetting<bool>(any, any));
    });

    testWidgets('unlocks troubleshooting and closes the page on the tenth '
        'tap', (tester) async {
      await pumpTile(tester, production);

      await tap(tester, 10);
      await tester.pumpAndSettle();

      verify(cubit.changeSetting(AppSetting.showTroubleshooting, true));
      expect(
        find.text('You now have access to troubleshooting settings.'),
        findsOneWidget,
      );
      expect(find.byType(BuildInfoTile), findsNothing);
    });

    testWidgets('does nothing once troubleshooting is unlocked', (
      tester,
    ) async {
      await pumpTile(tester, production, showTroubleshooting: true);

      await tap(tester, 10);

      expect(find.byType(SnackBar), findsNothing);
      verifyNever(cubit.changeSetting<bool>(any, any));
    });
  });
}
