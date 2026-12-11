import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/animated_visibility.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  Future<void> pumpVisibility(WidgetTester tester, {required bool visible}) =>
      tester.pumpLocalizedWidget(
        AnimatedVisibility(visible: visible, child: const Text('content')),
      );

  testWidgets('shows the child when visible', (tester) async {
    await pumpVisibility(tester, visible: true);

    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('hides the child when not visible', (tester) async {
    await pumpVisibility(tester, visible: false);

    expect(find.text('content'), findsNothing);
  });

  testWidgets('shows the child right away when becoming visible', (
    tester,
  ) async {
    await pumpVisibility(tester, visible: false);
    await pumpVisibility(tester, visible: true);

    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('keeps the child while fading out', (tester) async {
    await pumpVisibility(tester, visible: true);
    await pumpVisibility(tester, visible: false);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('hides the child once faded out', (tester) async {
    await pumpVisibility(tester, visible: true);
    await pumpVisibility(tester, visible: false);
    await tester.pumpAndSettle();

    expect(find.text('content'), findsNothing);
  });

  testWidgets('stays visible when shown again while fading out', (
    tester,
  ) async {
    await pumpVisibility(tester, visible: true);
    await pumpVisibility(tester, visible: false);
    await tester.pump(const Duration(milliseconds: 100));
    await pumpVisibility(tester, visible: true);
    await tester.pumpAndSettle();

    expect(find.text('content'), findsOneWidget);
  });
}
