import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/client.dart';

import '../../../../test_factory.dart';
import '../settings_test_helpers.dart';

Client _clientWithOpeningHours() => TestFactory.client().copyWith(
  openingHoursModules: () => [TestFactory.openingHoursModule()],
);

void main() {
  group('UserPermissions', () {
    test('hides the client page without any client permission', () {
      final user = TestFactory.user();

      expect(user.canViewClientSubPage, isFalse);
      expect(user.canViewAtLeastOneWebView, isFalse);
    });

    for (final permission in [
      Permission.canSeeClientCalls,
      Permission.canViewDialPlans,
      Permission.canViewStats,
    ]) {
      test('shows the client page and admin links with $permission', () {
        final user = TestFactory.user(permissions: {permission});

        expect(user.canViewClientSubPage, isTrue);
        expect(user.canViewAtLeastOneWebView, isTrue);
      });
    }

    test(
      'shows the client page but no admin links for temporary redirects',
      () {
        final user = TestFactory.user(
          permissions: {Permission.canChangeTemporaryRedirect},
        );

        expect(user.canViewClientSubPage, isTrue);
        expect(user.canViewAtLeastOneWebView, isFalse);
      },
    );

    test('ignores permissions that are unrelated to the client', () {
      final user = TestFactory.user(
        permissions: {
          Permission.canChangeMobileNumberFallback,
          Permission.canChangeOutgoingNumber,
        },
      );

      expect(user.canViewClientSubPage, isFalse);
    });
  });

  group('ClientSubPage', () {
    Future<MockSettingsCubit> pumpPage(
      WidgetTester tester,
      User user, {
      bool shouldShowOpeningHoursBasic = false,
    }) async {
      await registerUserWithSettings(user: user);
      final cubit = mockSettingsCubit(SettingsState(user: user));
      when(
        cubit.shouldShowOpeningHoursBasic,
      ).thenReturn(shouldShowOpeningHoursBasic);
      await tester.pumpSettingsWidget(
        const ClientSubPage(),
        cubit,
        wrapInScaffold: false,
      );
      return cubit;
    }

    testWidgets('is titled after the client', (tester) async {
      await pumpPage(
        tester,
        TestFactory.user(
          client: TestFactory.client(name: 'Acme'),
          permissions: {Permission.canViewStats},
        ),
      );

      expect(find.text('Acme'), findsOneWidget);
    });

    testWidgets('only links to what the user may see', (tester) async {
      await pumpPage(
        tester,
        TestFactory.user(
          permissions: {Permission.canSeeClientCalls, Permission.canViewStats},
        ),
      );

      expect(find.text('ADMIN'), findsOneWidget);
      expect(find.text('Calls'), findsOneWidget);
      expect(find.text('Statistics'), findsOneWidget);
      expect(find.text('Dial plan'), findsNothing);
      expect(find.text('Edit opening hours'), findsNothing);
    });

    testWidgets('links to the dial plan with the permission', (tester) async {
      await pumpPage(
        tester,
        TestFactory.user(permissions: {Permission.canViewDialPlans}),
      );

      expect(find.text('Dial plan'), findsOneWidget);
      expect(find.text('Calls'), findsNothing);
    });

    testWidgets('links to the opening hours when allowed', (tester) async {
      await pumpPage(
        tester,
        TestFactory.user(
          client: _clientWithOpeningHours(),
          permissions: {Permission.canChangeOpeningHours},
        ),
        shouldShowOpeningHoursBasic: true,
      );

      expect(find.text('Edit opening hours'), findsOneWidget);
    });

    testWidgets('hides the opening hours when not allowed', (tester) async {
      await pumpPage(
        tester,
        TestFactory.user(
          client: _clientWithOpeningHours(),
          permissions: {Permission.canViewStats},
        ),
      );

      expect(find.text('Edit opening hours'), findsNothing);
    });

    testWidgets('hides the opening hours without modules', (tester) async {
      await pumpPage(
        tester,
        TestFactory.user(permissions: {Permission.canViewStats}),
        shouldShowOpeningHoursBasic: true,
      );

      expect(find.text('Edit opening hours'), findsNothing);
    });
  });
}
