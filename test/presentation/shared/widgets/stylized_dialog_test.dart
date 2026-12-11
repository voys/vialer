import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/stylized_dialog.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  Future<void> showStylizedDialog(
    WidgetTester tester,
    StylizedDialog dialog,
  ) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());
    unawaited(showDialog<void>(context: context, builder: (_) => dialog));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the title, subtitle and content', (tester) async {
    await showStylizedDialog(
      tester,
      StylizedDialog(
        headerIcon: FontAwesomeIcons.star,
        title: 'Title',
        subtitle: 'Subtitle',
        content: const Text('Content'),
      ),
    );

    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Subtitle'), findsOneWidget);
    expect(find.text('Content'), findsOneWidget);
  });

  testWidgets('has no actions by default', (tester) async {
    await showStylizedDialog(
      tester,
      StylizedDialog(
        headerIcon: FontAwesomeIcons.star,
        title: 'Title',
        content: const SizedBox(),
      ),
    );

    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('adds a close button after the actions', (tester) async {
    await showStylizedDialog(
      tester,
      StylizedDialog(
        headerIcon: FontAwesomeIcons.star,
        title: 'Title',
        content: const SizedBox(),
        actions: [TextButton(onPressed: () {}, child: const Text('Other'))],
        closeButtonText: const Text('Close'),
      ),
    );

    final buttons = tester.widgetList<TextButton>(find.byType(TextButton));
    expect(buttons.map((b) => (b.child! as Text).data), ['Other', 'Close']);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(find.byType(StylizedDialog), findsNothing);
  });
}
