import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/dial_pad/keypad.dart';

import '../../../../utils/widget_test_wrapper.dart';

void main() {
  late TextEditingController controller;
  late ValueNotifier<bool> cursorShownNotifier;

  setUp(() {
    controller = TextEditingController();
    cursorShownNotifier = ValueNotifier(false);
  });

  tearDown(() {
    controller.dispose();
    cursorShownNotifier.dispose();
  });

  Future<void> pumpKeypad(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    Widget bottomCenterButton = const SizedBox(),
  }) => tester.pumpLocalizedWidget(
    Keypad(
      controller: controller,
      cursorShownNotifier: cursorShownNotifier,
      bottomCenterButton: bottomCenterButton,
    ),
    locale: locale,
  );

  Finder button(String value) =>
      find.widgetWithText(KeypadValueButton, value).first;

  const buttons = [
    ('1', ''),
    ('2', 'ABC'),
    ('3', 'DEF'),
    ('4', 'GHI'),
    ('5', 'JKL'),
    ('6', 'MNO'),
    ('7', 'PQRS'),
    ('8', 'TUV'),
    ('9', 'WXYZ'),
    ('*', ''),
    ('0', '+'),
    ('#', ''),
  ];

  testWidgets('shows twelve value buttons in dial pad order', (tester) async {
    await pumpKeypad(tester);

    expect(find.byType(KeypadValueButton), findsNWidgets(12));

    for (final (index, (primary, secondary)) in buttons.indexed) {
      final valueButton = find.byType(KeypadValueButton).at(index);

      expect(
        find.descendant(of: valueButton, matching: find.text(primary)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: valueButton, matching: find.text(secondary)),
        findsOneWidget,
      );
    }
  });

  testWidgets('shows the bottom center button', (tester) async {
    await pumpKeypad(tester, bottomCenterButton: const Text('Call'));

    expect(find.text('Call'), findsOneWidget);
  });

  group('tapping a button', () {
    for (final (value, _) in buttons) {
      testWidgets('enters $value', (tester) async {
        await pumpKeypad(tester);

        await tester.tap(button(value));
        await tester.pump();

        expect(controller.text, value);
      });
    }

    testWidgets('appends values in the order they were tapped', (
      tester,
    ) async {
      await pumpKeypad(tester);

      for (final (value, _) in buttons) {
        await tester.tap(button(value));
      }
      await tester.pump();

      expect(controller.text, '123456789*0#');
    });

    testWidgets('does not place a cursor when none was shown', (tester) async {
      await pumpKeypad(tester);

      await tester.tap(button('1'));
      await tester.pump();

      expect(controller.selection.baseOffset, -1);
      expect(cursorShownNotifier.value, isFalse);
    });

    testWidgets('moves a shown cursor along when there is no selection', (
      tester,
    ) async {
      cursorShownNotifier.value = true;
      controller.text = '12';
      await pumpKeypad(tester);

      await tester.tap(button('3'));
      await tester.pump();

      expect(controller.text, '123');
      expect(controller.selection, const TextSelection.collapsed(offset: 3));
    });

    testWidgets('inserts at the cursor and shows the cursor', (tester) async {
      controller.value = const TextEditingValue(
        text: '1234',
        selection: TextSelection.collapsed(offset: 1),
      );
      await pumpKeypad(tester);

      await tester.tap(button('5'));
      await tester.pump();

      expect(controller.text, '15234');
      expect(controller.selection, const TextSelection.collapsed(offset: 2));
      expect(cursorShownNotifier.value, isTrue);
    });

    testWidgets('replaces the selected text', (tester) async {
      controller.value = const TextEditingValue(
        text: '1234',
        selection: TextSelection(baseOffset: 1, extentOffset: 3),
      );
      await pumpKeypad(tester);

      await tester.tap(button('9'));
      await tester.pump();

      expect(controller.text, '194');
      expect(controller.selection, const TextSelection.collapsed(offset: 2));
    });
  });

  group('long pressing 0', () {
    testWidgets('enters a +', (tester) async {
      await pumpKeypad(tester);

      await tester.longPress(button('0'));
      await tester.pump();

      expect(controller.text, '+');
    });

    testWidgets('replaces the 0 after existing digits with a +', (
      tester,
    ) async {
      controller.text = '31';
      await pumpKeypad(tester);

      await tester.longPress(button('0'));
      await tester.pump();

      expect(controller.text, '31+');
    });

    testWidgets('enters a + at the cursor', (tester) async {
      controller.value = const TextEditingValue(
        text: '1234',
        selection: TextSelection.collapsed(offset: 2),
      );
      await pumpKeypad(tester);

      await tester.longPress(button('0'));
      await tester.pump();

      expect(controller.text, '12+34');
    });

    testWidgets('has no effect on other buttons', (tester) async {
      await pumpKeypad(tester);

      await tester.longPress(button('1'));
      await tester.pump();

      expect(controller.text, '1');
    });
  });

  group('semantics', () {
    testWidgets('keeps ABC together in English so it is pronounced right', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpKeypad(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel('2')),
        isSemantics(label: '2', hint: 'ABC'),
      );

      handle.dispose();
    });

    testWidgets('separates other letters so they are read one by one', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpKeypad(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel('6')),
        isSemantics(label: '6', hint: 'M N O'),
      );

      handle.dispose();
    });

    testWidgets('separates ABC in Dutch', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpKeypad(tester, locale: const Locale('nl'));

      expect(
        tester.getSemantics(find.bySemanticsLabel('2')),
        isSemantics(label: '2', hint: 'A B C'),
      );

      handle.dispose();
    });
  });
}
