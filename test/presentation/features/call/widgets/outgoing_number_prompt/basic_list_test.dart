import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/outgoing_number_prompt/outgoing_number_selection.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/basic_list.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/item.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  final first = TestFactory.outgoingNumber(number: '+31201111111');
  final second = TestFactory.outgoingNumber(number: '+31202222222');
  final third = TestFactory.outgoingNumber(number: '+31203333333');

  Iterable<OutgoingNumber> shownNumbers(WidgetTester tester) => tester
      .widgetList<OutgoingNumberItem>(find.byType(OutgoingNumberItem))
      .map((item) => item.item);

  testWidgets('lists all numbers except the current one', (tester) async {
    await tester.pumpLocalizedWidget(
      BasicList(
        OutgoingNumberSelectorState.ready(
          [first, second, third],
          [],
          second,
          false,
        ),
        onOutgoingNumberSelected: (_) {},
      ),
    );

    expect(find.text('All numbers'), findsOneWidget);
    expect(shownNumbers(tester), [first, third]);
  });

  testWidgets('lists every number when the current one is suppressed', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      BasicList(
        OutgoingNumberSelectorState.ready(
          [first, second],
          [],
          const OutgoingNumber.suppressed(),
          false,
        ),
        onOutgoingNumberSelected: (_) {},
      ),
    );

    expect(shownNumbers(tester), [first, second]);
  });

  testWidgets('selects a tapped number', (tester) async {
    final selected = <OutgoingNumber>[];
    await tester.pumpLocalizedWidget(
      BasicList(
        OutgoingNumberSelectorState.ready([first, second], [], first, false),
        onOutgoingNumberSelected: selected.add,
      ),
    );

    await tester.tap(find.byType(IconButton));

    expect(selected, [second]);
  });
}
