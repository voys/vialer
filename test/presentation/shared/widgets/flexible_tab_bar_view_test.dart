import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/flexible_tab_bar_view.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('shows nothing without children', (tester) async {
    await tester.pumpLocalizedWidget(
      const FlexibleTabBarView(controller: null, children: []),
    );

    expect(find.byType(TabBarView), findsNothing);
  });

  testWidgets('shows a single child without tabs', (tester) async {
    await tester.pumpLocalizedWidget(
      const FlexibleTabBarView(controller: null, children: [Text('only')]),
    );

    expect(find.text('only'), findsOneWidget);
    expect(find.byType(TabBarView), findsNothing);
  });

  testWidgets('shows several children in tabs', (tester) async {
    final controller = TabController(length: 2, vsync: const TestVSync());
    addTearDown(controller.dispose);

    await tester.pumpLocalizedWidget(
      FlexibleTabBarView(
        controller: controller,
        children: const [Text('first'), Text('second')],
      ),
    );

    expect(find.byType(TabBarView), findsOneWidget);
    expect(find.text('first'), findsOneWidget);

    controller.index = 1;
    await tester.pumpAndSettle();

    expect(find.text('second'), findsOneWidget);
  });
}
