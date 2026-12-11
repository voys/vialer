import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/dial_pad/key_input.dart';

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

  Future<void> pumpKeyInput(
    WidgetTester tester, {
    bool canDelete = true,
    VoidCallback? onDeleteAll,
  }) => tester.pumpLocalizedWidget(
    KeyInput(
      controller: controller,
      cursorShownNotifier: cursorShownNotifier,
      canDelete: canDelete,
      onDeleteAll: onDeleteAll,
    ),
  );

  final deleteButton = find.byType(InkResponse).last;

  testWidgets('is empty initially', (tester) async {
    await pumpKeyInput(tester);

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
  });

  testWidgets('shows text entered through the controller', (tester) async {
    await pumpKeyInput(tester);

    controller.text = '+31612345678';
    await tester.pump();

    expect(find.widgetWithText(KeyInput, '+31612345678'), findsOneWidget);
  });

  group('semantics label', () {
    testWidgets('describes the empty input field', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpKeyInput(tester);

      expect(
        find.bySemanticsLabel('Phone number input field'),
        findsOneWidget,
      );

      handle.dispose();
    });

    testWidgets('includes the number once entered', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpKeyInput(tester);

      controller.text = '123';
      await tester.pump();

      expect(
        find.bySemanticsLabel(RegExp('^Phone number input field, .+')),
        findsOneWidget,
      );

      handle.dispose();
    });
  });

  group('pasting', () {
    testWidgets('keeps phone number characters', (tester) async {
      await pumpKeyInput(tester);

      await tester.enterText(find.byType(TextField), '+31(0)6-12.34,5;6');
      await tester.pump();

      expect(controller.text, '+31(0)6-12.34,5;6');
    });
  });

  group('delete button', () {
    testWidgets('removes the last character without a cursor', (
      tester,
    ) async {
      controller.text = '123';
      await pumpKeyInput(tester);

      await tester.tap(deleteButton);
      await tester.pump();

      expect(controller.text, '12');
      expect(controller.selection.baseOffset, -1);
    });

    testWidgets('removes the character before the cursor', (tester) async {
      controller.value = const TextEditingValue(
        text: '1234',
        selection: TextSelection.collapsed(offset: 2),
      );
      await pumpKeyInput(tester);

      await tester.tap(deleteButton);
      await tester.pump();

      expect(controller.text, '134');
      expect(controller.selection, const TextSelection.collapsed(offset: 1));
    });

    testWidgets('does nothing with the cursor at the start', (tester) async {
      controller.value = const TextEditingValue(
        text: '1234',
        selection: TextSelection.collapsed(offset: 0),
      );
      await pumpKeyInput(tester);

      await tester.tap(deleteButton);
      await tester.pump();

      expect(controller.text, '1234');
    });

    testWidgets('removes the selected text', (tester) async {
      controller.value = const TextEditingValue(
        text: '1234',
        selection: TextSelection(baseOffset: 1, extentOffset: 3),
      );
      await pumpKeyInput(tester);

      await tester.tap(deleteButton);
      await tester.pump();

      expect(controller.text, '14');
      expect(controller.selection, const TextSelection.collapsed(offset: 1));
    });

    testWidgets('clears everything on long press', (tester) async {
      var deletedAll = false;
      controller.text = '1234';
      await pumpKeyInput(tester, onDeleteAll: () => deletedAll = true);

      await tester.longPress(deleteButton);
      await tester.pump();

      expect(controller.text, '');
      expect(deletedAll, isTrue);
    });

    testWidgets('does nothing when deleting is not allowed', (tester) async {
      var deletedAll = false;
      controller.text = '1234';
      await pumpKeyInput(
        tester,
        canDelete: false,
        onDeleteAll: () => deletedAll = true,
      );

      await tester.tap(deleteButton);
      await tester.longPress(deleteButton);
      await tester.pump();

      expect(controller.text, '1234');
      expect(deletedAll, isFalse);
    });

    testWidgets('is disabled while empty', (tester) async {
      await pumpKeyInput(tester);

      expect(tester.widget<InkResponse>(deleteButton).onTap, isNull);

      controller.text = '1';
      await tester.pump();

      expect(tester.widget<InkResponse>(deleteButton).onTap, isNotNull);

      controller.clear();
      await tester.pump();

      expect(tester.widget<InkResponse>(deleteButton).onTap, isNull);
    });
  });
}
