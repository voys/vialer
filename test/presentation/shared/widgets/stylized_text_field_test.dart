import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/stylized_text_field.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('shows the label and hint', (tester) async {
    await tester.pumpLocalizedWidget(
      StylizedTextField(labelText: 'Email', hintText: 'you@example.com'),
    );

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('you@example.com'), findsOneWidget);
  });

  testWidgets('reports changes and fills the controller', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final changes = <String>[];
    await tester.pumpLocalizedWidget(
      StylizedTextField(controller: controller, onChanged: changes.add),
    );

    await tester.enterText(find.byType(TextField), 'hello');

    expect(controller.text, 'hello');
    expect(changes, ['hello']);
  });

  testWidgets('applies its input formatters', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpLocalizedWidget(
      StylizedTextField(
        controller: controller,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
    );

    await tester.enterText(find.byType(TextField), 'a1b2');

    expect(controller.text, '12');
  });

  testWidgets('can obscure its text', (tester) async {
    await tester.pumpLocalizedWidget(StylizedTextField(obscureText: true));

    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
  });

  testWidgets('cannot be edited when disabled', (tester) async {
    await tester.pumpLocalizedWidget(StylizedTextField(enabled: false));

    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('colours the prefix icon when there is an error', (
    tester,
  ) async {
    final context = await tester.pumpLocalizedWidget(
      StylizedTextField(prefixIcon: FontAwesomeIcons.at, hasError: true),
    );

    expect(
      tester.widget<Icon>(find.byType(Icon)).color,
      context.brand.theme.colors.errorContent,
    );
  });

  testWidgets('uses grey for the prefix icon without an error', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      StylizedTextField(prefixIcon: FontAwesomeIcons.at),
    );

    expect(
      tester.widget<Icon>(find.byType(Icon)).color,
      StylizedTextField.color,
    );
  });

  testWidgets('shows the prefix widget without a prefix icon', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      StylizedTextField(prefixWidget: const Text('+31')),
    );

    expect(find.text('+31'), findsOneWidget);
  });

  testWidgets('only draws a border when bordered', (tester) async {
    InputBorder? borderOf(WidgetTester tester) => tester
        .widget<TextField>(find.byType(TextField))
        .decoration!
        .enabledBorder;

    await tester.pumpLocalizedWidget(StylizedTextField());
    expect(borderOf(tester)!.borderSide, BorderSide.none);

    await tester.pumpLocalizedWidget(StylizedTextField(bordered: true));
    expect(borderOf(tester)!.borderSide, isNot(BorderSide.none));
  });
}
