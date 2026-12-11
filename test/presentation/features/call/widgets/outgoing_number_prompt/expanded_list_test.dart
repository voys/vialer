import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/outgoing_number_prompt/outgoing_number_selection.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/expanded_list.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/item.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  final sales = TestFactory.outgoingNumber(
    number: '+31203333333',
    description: 'Sales',
  );
  final support = TestFactory.outgoingNumber(
    number: '+31201111111',
    description: 'Support',
  );
  final finance = TestFactory.outgoingNumber(
    number: '+31502222222',
    description: 'Finance',
  );
  final head = TestFactory.outgoingNumber(number: '+31104444444');
  final all = [sales, support, finance, head];

  late List<OutgoingNumber> selected;

  setUp(() => selected = []);

  Future<void> pumpExpandedList(
    WidgetTester tester, {
    Iterable<OutgoingNumber> recent = const [],
    OutgoingNumber? current,
  }) => tester.pumpLocalizedWidget(
    ExpandedList(
      OutgoingNumberSelectorState.ready(all, recent, current ?? head, false),
      onOutgoingNumberSelected: selected.add,
    ),
  );

  Iterable<OutgoingNumber> shownNumbers(
    WidgetTester tester, [
    Finder? within,
  ]) => tester
      .widgetList<OutgoingNumberItem>(
        within != null
            ? find.descendant(
                of: within,
                matching: find.byType(OutgoingNumberItem),
              )
            : find.byType(OutgoingNumberItem),
      )
      .map((item) => item.item);

  final dialog = find.byType(SimpleDialog);

  Future<void> openAllNumbers(WidgetTester tester) async {
    await tester.tap(find.text('Select a phone number'));
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String term) async {
    await tester.enterText(find.byType(TextField), term);
    await tester.pump();
  }

  group('recently chosen numbers', () {
    testWidgets('are listed except for the current one', (tester) async {
      await pumpExpandedList(
        tester,
        recent: [support, head, finance],
        current: head,
      );

      expect(find.text('Recently chosen'), findsOneWidget);
      expect(shownNumbers(tester), [support, finance]);
    });

    testWidgets('are hidden when there are none', (tester) async {
      await pumpExpandedList(tester);

      expect(find.text('Recently chosen'), findsNothing);
      expect(shownNumbers(tester), isEmpty);
    });

    testWidgets('are hidden when only the current one was chosen', (
      tester,
    ) async {
      await pumpExpandedList(tester, recent: [head], current: head);

      expect(find.text('Recently chosen'), findsNothing);
    });

    testWidgets('can be selected', (tester) async {
      await pumpExpandedList(tester, recent: [support]);

      await tester.tap(find.byType(IconButton));

      expect(selected, [support]);
    });
  });

  group('all numbers dialog', () {
    testWidgets('lists every number sorted by number', (tester) async {
      await pumpExpandedList(tester);

      await openAllNumbers(tester);

      expect(shownNumbers(tester, dialog), [head, support, sales, finance]);
    });

    testWidgets('highlights only the current number', (tester) async {
      await pumpExpandedList(tester, current: support);

      await openAllNumbers(tester);

      final items = tester.widgetList<OutgoingNumberItem>(
        find.descendant(of: dialog, matching: find.byType(OutgoingNumberItem)),
      );
      expect(items.where((i) => i.active).map((i) => i.item), [support]);
      expect(items.every((i) => i.highlight), isTrue);
    });

    testWidgets('filters on the number', (tester) async {
      await pumpExpandedList(tester);
      await openAllNumbers(tester);

      await search(tester, '+3120');

      expect(shownNumbers(tester, dialog), [support, sales]);
    });

    testWidgets('filters on the description', (tester) async {
      await pumpExpandedList(tester);
      await openAllNumbers(tester);

      await search(tester, 'Fin');

      expect(shownNumbers(tester, dialog), [finance]);
    });

    testWidgets('shows no list when nothing matches', (tester) async {
      await pumpExpandedList(tester);
      await openAllNumbers(tester);

      await search(tester, 'nothing like this');

      expect(shownNumbers(tester, dialog), isEmpty);
      expect(find.byType(ListView), findsNothing);
    });

    testWidgets('selecting a number closes the dialog and selects it', (
      tester,
    ) async {
      await pumpExpandedList(tester);
      await openAllNumbers(tester);

      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('Finance'),
            matching: find.byType(OutgoingNumberItem),
          ),
          matching: find.byType(IconButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(selected, [finance]);
    });

    testWidgets('the close button first clears the search', (tester) async {
      await pumpExpandedList(tester);
      await openAllNumbers(tester);
      await search(tester, 'Fin');

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(dialog, findsOneWidget);
      expect(shownNumbers(tester, dialog), hasLength(4));
    });

    testWidgets('the close button closes without a search', (tester) async {
      await pumpExpandedList(tester);
      await openAllNumbers(tester);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(selected, isEmpty);
    });
  });
}
