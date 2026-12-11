import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/item.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  late List<OutgoingNumber> selected;

  setUp(() => selected = []);

  Future<void> pumpItem(
    WidgetTester tester,
    OutgoingNumber item, {
    bool active = false,
    bool highlight = false,
    bool showIcon = false,
  }) => tester.pumpLocalizedWidget(
    OutgoingNumberItem(
      item: item,
      onOutgoingNumberSelected: selected.add,
      active: active,
      highlight: highlight,
      showIcon: showIcon,
    ),
  );

  BoxDecoration? rowDecoration(WidgetTester tester) =>
      tester
              .widget<Container>(
                find
                    .descendant(
                      of: find.byType(OutgoingNumberItem),
                      matching: find.byType(Container),
                    )
                    .first,
              )
              .decoration
          as BoxDecoration?;

  testWidgets('formats the number', (tester) async {
    await pumpItem(
      tester,
      TestFactory.outgoingNumber(number: '+31201234567'),
    );

    expect(find.text('(+31) 20 1234567'), findsOneWidget);
  });

  testWidgets('shows the description below the number', (tester) async {
    await pumpItem(
      tester,
      TestFactory.outgoingNumber(number: '+31201234567', description: 'Sales'),
    );

    expect(find.text('Sales'), findsOneWidget);
  });

  testWidgets('shows only the number for a blank description', (
    tester,
  ) async {
    await pumpItem(
      tester,
      TestFactory.outgoingNumber(number: '+31201234567', description: '  '),
    );

    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('shows a suppressed number as anonymous', (tester) async {
    await pumpItem(tester, const OutgoingNumber.suppressed());

    expect(find.text('Anonymous'), findsOneWidget);
    expect(find.text('Your number will not be visible'), findsOneWidget);
  });

  testWidgets('selects the number with the phone button', (tester) async {
    final number = TestFactory.outgoingNumber();
    await pumpItem(tester, number);

    await tester.tap(find.byType(IconButton));

    expect(selected, [number]);
  });

  group('icon', () {
    testWidgets('is hidden by default', (tester) async {
      await pumpItem(tester, TestFactory.outgoingNumber());

      expect(find.byIcon(FontAwesomeIcons.simCard.data), findsNothing);
    });

    testWidgets('is a sim card for a regular number', (tester) async {
      await pumpItem(tester, TestFactory.outgoingNumber(), showIcon: true);

      expect(find.byIcon(FontAwesomeIcons.simCard.data), findsOneWidget);
    });

    testWidgets('is a crossed out eye for a suppressed number', (
      tester,
    ) async {
      await pumpItem(
        tester,
        const OutgoingNumber.suppressed(),
        showIcon: true,
      );

      expect(find.byIcon(FontAwesomeIcons.eyeSlash.data), findsOneWidget);
    });
  });

  group('highlight', () {
    testWidgets('marks an active number when asked to', (tester) async {
      await pumpItem(
        tester,
        TestFactory.outgoingNumber(),
        active: true,
        highlight: true,
      );

      expect(rowDecoration(tester), isNotNull);
    });

    testWidgets('does not mark an inactive number', (tester) async {
      await pumpItem(tester, TestFactory.outgoingNumber(), highlight: true);

      expect(rowDecoration(tester), isNull);
    });

    testWidgets('does not mark an active number by default', (tester) async {
      await pumpItem(tester, TestFactory.outgoingNumber(), active: true);

      expect(rowDecoration(tester), isNull);
    });
  });
}
