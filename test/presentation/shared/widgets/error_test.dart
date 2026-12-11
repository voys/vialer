import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/error.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  Future<void> pumpAlert(
    WidgetTester tester, {
    bool visible = true,
    bool inline = true,
    String? title,
  }) => tester.pumpLocalizedWidget(
    ErrorAlert(
      visible: visible,
      inline: inline,
      title: title,
      message: 'Something went wrong',
    ),
  );

  testWidgets('shows the message', (tester) async {
    await pumpAlert(tester);

    expect(find.text('Something went wrong'), findsOneWidget);
  });

  testWidgets('shows the title when given', (tester) async {
    await pumpAlert(tester, title: 'Oops');

    expect(find.text('Oops'), findsOneWidget);
  });

  testWidgets('hides the message when not visible', (tester) async {
    await pumpAlert(tester, visible: false);

    expect(find.text('Something went wrong'), findsNothing);
  });

  testWidgets('adds space below when not inline', (tester) async {
    await pumpAlert(tester, inline: false);

    final padding = tester.widget<Padding>(
      find
          .ancestor(
            of: find.byType(Column).first,
            matching: find.byType(Padding),
          )
          .first,
    );

    expect(padding.padding, const EdgeInsets.only(bottom: 16));
  });

  testWidgets('adds no space below when inline', (tester) async {
    await pumpAlert(tester);

    final padding = tester.widget<Padding>(
      find
          .ancestor(
            of: find.byType(Column).first,
            matching: find.byType(Padding),
          )
          .first,
    );

    expect(padding.padding, EdgeInsets.zero);
  });
}
