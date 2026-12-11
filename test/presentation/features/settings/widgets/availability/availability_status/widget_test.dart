import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/presentation/features/settings/widgets/availability/availability_status/widget.dart';
import 'package:vialer/presentation/features/settings/widgets/availability/button.dart';

import '../../../../../../test_factory.dart';
import '../../../../../../utils/widget_test_wrapper.dart';

void main() {
  Future<List<UserAvailabilityStatus>> pumpPicker(
    WidgetTester tester, {
    UserAvailabilityStatus status = UserAvailabilityStatus.online,
    bool enabled = true,
    bool isRingingDeviceOffline = false,
  }) async {
    final changes = <UserAvailabilityStatus>[];
    await tester.pumpLocalizedWidget(
      SingleChildScrollView(
        child: AvailabilityStatusPicker(
          onStatusChanged: changes.add,
          user: TestFactory.user(),
          userAvailabilityStatus: status,
          isRingingDeviceOffline: isRingingDeviceOffline,
          enabled: enabled,
        ),
      ),
    );
    return changes;
  }

  AvailabilityButton button(WidgetTester tester, String text) =>
      tester.widget<AvailabilityButton>(
        find.widgetWithText(AvailabilityButton, text),
      );

  Opacity opacity(WidgetTester tester, String text) => tester.widget<Opacity>(
    find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first,
  );

  testWidgets('offers every status', (tester) async {
    await pumpPicker(tester);

    expect(find.text("What's your status?"), findsOneWidget);
    expect(find.text('AVAILABLE'), findsOneWidget);
    expect(find.text('AVAILABLE FOR COLLEAGUES ONLY'), findsOneWidget);
    expect(find.text('DO NOT DISTURB'), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);
  });

  testWidgets('highlights only the current status', (tester) async {
    await pumpPicker(tester, status: UserAvailabilityStatus.doNotDisturb);

    expect(button(tester, 'DO NOT DISTURB').isActive, isTrue);
    expect(button(tester, 'AVAILABLE').isActive, isFalse);
    expect(button(tester, 'OFFLINE').isActive, isFalse);
  });

  for (final (text, status) in [
    ('AVAILABLE', UserAvailabilityStatus.online),
    (
      'AVAILABLE FOR COLLEAGUES ONLY',
      UserAvailabilityStatus.availableForColleagues,
    ),
    ('DO NOT DISTURB', UserAvailabilityStatus.doNotDisturb),
    ('OFFLINE', UserAvailabilityStatus.offline),
  ]) {
    testWidgets('changes the status to $status', (tester) async {
      final changes = await pumpPicker(tester);

      await tester.tap(find.text(text));

      expect(changes, [status]);
    });
  }

  testWidgets('ignores taps and is faded while disabled', (tester) async {
    final changes = await pumpPicker(tester, enabled: false);

    await tester.tap(find.text('OFFLINE'));

    expect(changes, isEmpty);
    expect(opacity(tester, 'OFFLINE').opacity, 0.5);
  });

  testWidgets('warns on the current status when the phone is offline', (
    tester,
  ) async {
    await pumpPicker(tester, isRingingDeviceOffline: true);

    expect(find.text('UNAVAILABLE (PHONE IS OFFLINE)'), findsOneWidget);
    expect(find.text('AVAILABLE'), findsNothing);
    expect(find.text('AVAILABLE FOR COLLEAGUES ONLY'), findsOneWidget);
  });

  testWidgets('warns on colleagues only when the phone is offline', (
    tester,
  ) async {
    await pumpPicker(
      tester,
      status: UserAvailabilityStatus.availableForColleagues,
      isRingingDeviceOffline: true,
    );

    expect(find.text('UNAVAILABLE (PHONE IS OFFLINE)'), findsOneWidget);
    expect(find.text('AVAILABLE'), findsOneWidget);
  });

  testWidgets('does not warn about the phone while on do not disturb', (
    tester,
  ) async {
    await pumpPicker(
      tester,
      status: UserAvailabilityStatus.doNotDisturb,
      isRingingDeviceOffline: true,
    );

    expect(find.text('UNAVAILABLE (PHONE IS OFFLINE)'), findsNothing);
  });
}
