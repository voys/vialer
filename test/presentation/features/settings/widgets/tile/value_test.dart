import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/settings.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/value.dart';

import '../../../../../test_factory.dart';
import '../../settings_test_helpers.dart';

void main() {
  late User user;
  late MockSettingsCubit cubit;

  setUp(() async {
    user = await registerUserWithSettings(
      settings: {AppSetting.showClientCalls: true},
    );
    cubit = mockSettingsCubit(SettingsState(user: user));
  });

  group('BoolSettingValue', () {
    testWidgets('shows the stored value', (tester) async {
      await tester.pumpSettingsWidget(
        BoolSettingValue(user.settings, AppSetting.showClientCalls),
        cubit,
      );

      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    });

    testWidgets('shows the default when nothing is stored', (tester) async {
      await tester.pumpSettingsWidget(
        BoolSettingValue(
          user.settings,
          AppSetting.alwaysShowCallerNameInRecents,
        ),
        cubit,
      );

      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });

    testWidgets('changes the setting when toggled', (tester) async {
      await tester.pumpSettingsWidget(
        BoolSettingValue(user.settings, AppSetting.showClientCalls),
        cubit,
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      verify(cubit.canChangeRemoteSettings([AppSetting.showClientCalls]));
      verify(cubit.changeSetting(AppSetting.showClientCalls, false));
    });

    testWidgets('uses a custom handler instead of changing the setting', (
      tester,
    ) async {
      bool? changedTo;
      await tester.pumpSettingsWidget(
        BoolSettingValue(
          user.settings,
          AppSetting.showClientCalls,
          onChanged: (_, _, value) => changedTo = value,
        ),
        cubit,
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(changedTo, isFalse);
      verifyNever(cubit.changeSetting<bool>(any, any));
    });

    testWidgets('is disabled without a handler', (tester) async {
      await tester.pumpSettingsWidget(
        BoolSettingValue(
          user.settings,
          AppSetting.showClientCalls,
          onChanged: null,
        ),
        cubit,
      );

      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    });

    testWidgets(
      'shows a Cupertino switch on iOS',
      (tester) async {
        await tester.pumpSettingsWidget(
          onIOS(BoolSettingValue(user.settings, AppSetting.showClientCalls)),
          cubit,
        );

        expect(find.byType(CupertinoSwitch), findsOneWidget);
        expect(find.byType(Switch), findsNothing);
      },
    );
  });

  group('runIfSettingCanBeChanged', () {
    testWidgets('runs the block when the setting can be changed', (
      tester,
    ) async {
      await tester.pumpSettingsWidget(const SizedBox(), cubit);
      var ran = false;

      await runIfSettingCanBeChanged(
        tester.element(find.byType(SizedBox)),
        [CallSetting.mobileNumber],
        () => ran = true,
      );
      await tester.pumpAndSettle();

      expect(ran, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('explains why when the setting cannot be changed', (
      tester,
    ) async {
      when(cubit.canChangeRemoteSettings(any)).thenAnswer((_) async => false);
      await tester.pumpSettingsWidget(const SizedBox(), cubit);
      var ran = false;

      await runIfSettingCanBeChanged(
        tester.element(find.byType(SizedBox)),
        [CallSetting.mobileNumber],
        () => ran = true,
      );
      await tester.pumpAndSettle();

      expect(ran, isFalse);
      expect(find.text('No internet connection'), findsOneWidget);
      expect(
        find.textContaining('cannot be changed while you are not connected'),
        findsOneWidget,
      );
    });

    testWidgets('closes the explanation', (tester) async {
      when(cubit.canChangeRemoteSettings(any)).thenAnswer((_) async => false);
      await tester.pumpSettingsWidget(const SizedBox(), cubit);

      await runIfSettingCanBeChanged(
        tester.element(find.byType(SizedBox)),
        [CallSetting.mobileNumber],
        () {},
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('changes all settings at once', (tester) async {
      await tester.pumpSettingsWidget(const SizedBox(), cubit);
      final Settings settings = {
        AppSetting.showClientCalls: false,
        CallSetting.useVoip: true,
      };

      await defaultOnSettingsChanged<Object>(
        tester.element(find.byType(SizedBox)),
        settings,
      );

      verify(cubit.canChangeRemoteSettings(settings.keys));
      verify(cubit.changeSettings(settings));
    });
  });

  group('StringSettingValue', () {
    testWidgets('shows a stored string', (tester) async {
      await registerUserWithSettings(
        user: user,
        settings: {CallSetting.mobileNumber: TestFactory.mobileNumber},
      );

      await tester.pumpSettingsWidget(
        StringSettingValue<String>(user.settings, CallSetting.mobileNumber),
        cubit,
      );

      expect(find.text(TestFactory.mobileNumber), findsOneWidget);
    });

    testWidgets('shows nothing when the setting is not stored', (
      tester,
    ) async {
      await tester.pumpSettingsWidget(
        StringSettingValue<String>(user.settings, CallSetting.mobileNumber),
        cubit,
      );

      expect(tester.widget<Text>(find.byType(Text)).data, isEmpty);
    });

    testWidgets('converts other values to a string', (tester) async {
      await registerUserWithSettings(
        user: user,
        settings: {
          CallSetting.outgoingNumber: const OutgoingNumber.unsuppressed(
            TestFactory.mobileNumber,
          ),
        },
      );

      await tester.pumpSettingsWidget(
        StringSettingValue<OutgoingNumber>(
          user.settings,
          CallSetting.outgoingNumber,
          value: (number) => number.valueOrEmpty,
        ),
        cubit,
      );

      expect(find.text(TestFactory.mobileNumber), findsOneWidget);
    });
  });

  group('StringValue', () {
    testWidgets('is bold by default', (tester) async {
      await tester.pumpSettingsWidget(const StringValue('Value'), cubit);

      expect(
        tester.widget<Text>(find.text('Value')).style?.fontWeight,
        FontWeight.bold,
      );
    });

    testWidgets('can be shown without bold', (tester) async {
      await tester.pumpSettingsWidget(
        const StringValue('Value', bold: false),
        cubit,
      );

      expect(tester.widget<Text>(find.text('Value')).style?.fontWeight, isNull);
    });
  });
}
