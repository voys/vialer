import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/API/voipgrid/voipgrid_service.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/settings/widgets/availability/button.dart';
import 'package:vialer/presentation/features/settings/widgets/availability/ringing_device/multiple_ringing_device_dropdown.dart';
import 'package:vialer/presentation/features/settings/widgets/availability/ringing_device/widget.dart';

import '../../../../../../mocks.dart';
import '../../../../../../test_factory.dart';
import '../../../../../../utils/dependency_locator.dart';
import '../../../../../../utils/widget_test_wrapper.dart';
import '../../../settings_test_helpers.dart';

final appAccount = TestFactory.phoneAccount(id: 100, description: 'App');
final webphone = TestFactory.phoneAccount(id: 200, description: 'Web');
final deskPhone = TestFactory.phoneAccount(
  id: 300,
  accountId: 300,
  description: 'Desk',
);
final offlineDeskPhone = TestFactory.phoneAccount(
  id: 301,
  accountId: 301,
  description: 'Old desk',
  isOnline: false,
);
final forwarding = TestFactory.fixedDestination(id: 400, description: 'Home');

/// Stores a user with an app and webphone account that currently rings on
/// [destination].
Future<User> registerRingingUser({
  required Destination destination,
  required List<Destination> destinations,
}) async {
  final user = await registerUserWithSettings(
    user: TestFactory.user(
      appAccountUrl: Uri.parse('https://example.com/app/${appAccount.id}/'),
      webphoneAccountId: webphone.id.toString(),
    ),
    settings: {CallSetting.destination: destination.identifier},
  );
  dependencyLocator<StorageRepository>().availableDestinations = destinations;
  registerMock<DestinationRepository>(
    DestinationRepository(MockVoipgridService()),
  );
  // Unused, but the repository needs a service.
  registerMock<VoipgridService>(MockVoipgridService());
  return user;
}

void main() {
  late List<Destination> changes;

  Future<void> pumpRingingDevice(
    WidgetTester tester, {
    Destination? destination,
    List<Destination>? destinations,
    UserAvailabilityStatus status = UserAvailabilityStatus.online,
    bool enabled = true,
    bool isRingingDeviceOffline = false,
  }) async {
    destinations ??= [appAccount, webphone, deskPhone, forwarding];
    final user = await registerRingingUser(
      destination: destination ?? appAccount,
      destinations: destinations,
    );
    changes = [];
    await tester.pumpLocalizedWidget(
      SingleChildScrollView(
        child: RingingDevice(
          user: user,
          destinations: destinations,
          onDestinationChanged: changes.add,
          userAvailabilityStatus: status,
          isRingingDeviceOffline: isRingingDeviceOffline,
          enabled: enabled,
        ),
      ),
    );
  }

  double opacity(WidgetTester tester) => tester
      .widget<Opacity>(
        find
            .descendant(
              of: find.byType(RingingDevice),
              matching: find.byType(Opacity),
            )
            .first,
      )
      .opacity;

  AvailabilityButton button(WidgetTester tester, String text) =>
      tester.widget<AvailabilityButton>(
        find.widgetWithText(AvailabilityButton, text),
      );

  group('device buttons', () {
    testWidgets('shows a button per type of device', (tester) async {
      await pumpRingingDevice(tester);

      expect(find.text('Where do you want to receive calls?'), findsOneWidget);
      expect(find.text('APP'), findsOneWidget);
      expect(find.text('WEBPHONE'), findsOneWidget);
      expect(find.text('DESK PHONE'), findsOneWidget);
      expect(find.text('CALL FORWARDING'), findsOneWidget);
    });

    testWidgets('only shows devices the user has', (tester) async {
      await pumpRingingDevice(
        tester,
        destination: deskPhone,
        destinations: [deskPhone],
      );

      expect(find.text('APP'), findsNothing);
      expect(find.text('WEBPHONE'), findsNothing);
      expect(find.text('CALL FORWARDING'), findsNothing);
      expect(find.text('DESK PHONE'), findsOneWidget);
    });

    testWidgets('highlights the device that rings', (tester) async {
      await pumpRingingDevice(tester, destination: webphone);

      expect(button(tester, 'WEBPHONE').isActive, isTrue);
      expect(button(tester, 'APP').isActive, isFalse);
    });

    for (final (text, destination) in [
      ('APP', appAccount),
      ('WEBPHONE', webphone),
      ('DESK PHONE', deskPhone),
      ('CALL FORWARDING', forwarding),
    ]) {
      testWidgets('rings on the ${destination.identifier} when $text is '
          'tapped', (tester) async {
        await pumpRingingDevice(
          tester,
          destination: const Destination.unknown(),
        );

        await tester.tap(find.text(text));

        expect(changes, [destination]);
      });
    }

    testWidgets('picks an online desk phone', (tester) async {
      await pumpRingingDevice(
        tester,
        destinations: [appAccount, offlineDeskPhone, deskPhone],
      );

      await tester.tap(find.text('DESK PHONE'));

      expect(changes, [deskPhone]);
    });

    testWidgets('ignores taps while disabled', (tester) async {
      await pumpRingingDevice(tester, enabled: false);

      await tester.tap(find.text('WEBPHONE'));

      expect(changes, isEmpty);
    });
  });

  group('availability', () {
    for (final status in [
      UserAvailabilityStatus.doNotDisturb,
      UserAvailabilityStatus.offline,
    ]) {
      testWidgets('is faded and ignores taps on $status', (tester) async {
        await pumpRingingDevice(tester, status: status);

        await tester.tap(find.text('WEBPHONE'));

        expect(opacity(tester), 0.5);
        expect(changes, isEmpty);
      });
    }

    testWidgets('stays usable on do not disturb when the phone is offline', (
      tester,
    ) async {
      await pumpRingingDevice(
        tester,
        status: UserAvailabilityStatus.doNotDisturb,
        isRingingDeviceOffline: true,
      );

      await tester.tap(find.text('WEBPHONE'));

      expect(opacity(tester), 1);
      expect(changes, [webphone]);
    });

    testWidgets('is usable when available for colleagues', (tester) async {
      await pumpRingingDevice(
        tester,
        status: UserAvailabilityStatus.availableForColleagues,
      );

      expect(opacity(tester), 1);
    });

    testWidgets('warns when the phone that rings is offline', (tester) async {
      await pumpRingingDevice(tester, isRingingDeviceOffline: true);

      expect(
        find.textContaining('Your phone is offline.'),
        findsOneWidget,
      );
    });

    testWidgets('does not warn while the phone is online', (tester) async {
      await pumpRingingDevice(tester);

      expect(find.textContaining('Your phone is offline.'), findsNothing);
    });
  });

  group('offline devices', () {
    testWidgets('warns instead of ringing on offline desk phones', (
      tester,
    ) async {
      await pumpRingingDevice(
        tester,
        destinations: [appAccount, offlineDeskPhone],
      );

      await tester.tap(find.text('DESK PHONE'));
      await tester.pump();

      expect(changes, isEmpty);
      expect(
        find.textContaining('Desk phone is offline.'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.textContaining('Desk phone is offline.'), findsNothing);
    });
  });

  group('ringingDevice', () {
    Future<RingingDeviceType> ringingDeviceFor(Destination destination) async {
      final user = await registerRingingUser(
        destination: destination,
        destinations: [appAccount, webphone, deskPhone, forwarding],
      );
      return user.ringingDevice;
    }

    test('is the app for the app account', () async {
      expect(await ringingDeviceFor(appAccount), RingingDeviceType.mobile);
    });

    test('is the webphone for the webphone account', () async {
      expect(await ringingDeviceFor(webphone), RingingDeviceType.webphone);
    });

    test('is a desk phone for other accounts', () async {
      expect(await ringingDeviceFor(deskPhone), RingingDeviceType.deskPhone);
    });

    test('is forwarding for a phone number', () async {
      expect(await ringingDeviceFor(forwarding), RingingDeviceType.fixed);
    });

    test('is unknown when not available', () async {
      expect(
        await ringingDeviceFor(const Destination.notAvailable()),
        RingingDeviceType.unknown,
      );
    });

    test('is unknown without a stored destination', () async {
      final user = await registerUserWithSettings();

      expect(user.currentDestination, const Destination.unknown());
      expect(user.ringingDevice, RingingDeviceType.unknown);
    });
  });

  group('MultipleRingingDeviceDropdown', () {
    Future<void> pumpDropdown(
      WidgetTester tester, {
      required Destination destination,
      required List<Destination> destinations,
      bool enabled = true,
      bool loading = false,
    }) async {
      final user = await registerRingingUser(
        destination: destination,
        destinations: destinations,
      );
      changes = [];
      await tester.pumpLocalizedWidget(
        MultipleRingingDeviceDropdown(
          user: user,
          destinations: destinations,
          enabled: enabled,
          loading: loading,
          onDestinationChanged: changes.add,
        ),
      );
    }

    final secondDeskPhone = TestFactory.phoneAccount(
      id: 302,
      accountId: 302,
      description: 'Second desk',
    );

    testWidgets('lists the desk phones when one rings', (tester) async {
      await pumpDropdown(
        tester,
        destination: deskPhone,
        destinations: [appAccount, deskPhone, secondDeskPhone],
      );

      expect(
        find.text('${deskPhone.internalNumber} / Desk'),
        findsOneWidget,
      );

      await tester.tap(find.byType(DropdownButton<Destination>));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .text(
              '${secondDeskPhone.internalNumber} / '
              'Second desk',
            )
            .last,
      );
      await tester.pumpAndSettle();

      expect(changes, [secondDeskPhone]);
    });

    testWidgets('cannot pick an offline desk phone', (tester) async {
      await pumpDropdown(
        tester,
        destination: deskPhone,
        destinations: [deskPhone, offlineDeskPhone],
      );

      await tester.tap(find.byType(DropdownButton<Destination>));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('${offlineDeskPhone.internalNumber} / Old desk').last,
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      expect(changes, isEmpty);
    });

    testWidgets('cannot be changed with a single option', (tester) async {
      await pumpDropdown(
        tester,
        destination: appAccount,
        destinations: [appAccount, deskPhone],
      );

      expect(
        tester
            .widget<DropdownButton<Destination>>(
              find.byType(DropdownButton<Destination>),
            )
            .onChanged,
        isNull,
      );
    });

    testWidgets('cannot be changed while disabled', (tester) async {
      await pumpDropdown(
        tester,
        destination: deskPhone,
        destinations: [deskPhone, secondDeskPhone],
        enabled: false,
      );

      expect(
        tester
            .widget<DropdownButton<Destination>>(
              find.byType(DropdownButton<Destination>),
            )
            .onChanged,
        isNull,
      );
    });

    testWidgets('lists the forwarding numbers when nothing rings', (
      tester,
    ) async {
      await pumpDropdown(
        tester,
        destination: const Destination.unknown(),
        destinations: [deskPhone, forwarding],
      );

      expect(
        find.text('${forwarding.phoneNumber} / Home'),
        findsOneWidget,
      );
    });

    testWidgets('says the user is offline when not available', (
      tester,
    ) async {
      await pumpDropdown(
        tester,
        destination: const Destination.notAvailable(),
        destinations: [deskPhone, forwarding],
      );

      expect(find.text('You are offline.'), findsOneWidget);
    });

    testWidgets('shows a spinner while loading', (tester) async {
      await pumpDropdown(
        tester,
        destination: deskPhone,
        destinations: [deskPhone],
        loading: true,
      );

      expect(find.byType(DropdownButton<Destination>), findsNothing);
      expect(find.text('${deskPhone.internalNumber} / Desk'), findsNothing);
    });

    testWidgets('is hidden without relevant destinations', (tester) async {
      await pumpDropdown(
        tester,
        destination: const Destination.unknown(),
        destinations: [deskPhone],
      );

      expect(
        tester.widget<Visibility>(find.byType(Visibility)).visible,
        isFalse,
      );
    });
  });
}
