import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/loading_spinner_dropdown.dart';
import 'package:vialer/presentation/shared/widgets/stylized_dropdown.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  const items = [
    DropdownMenuItem(value: 1, child: Text('One')),
    DropdownMenuItem(value: 2, child: Text('Two')),
  ];

  testWidgets('shows the selected item', (tester) async {
    await tester.pumpLocalizedWidget(
      StylizedDropdown<int>(value: 2, items: items, onChanged: (_) {}),
    );

    expect(find.text('Two'), findsOneWidget);
    expect(find.text('One'), findsNothing);
  });

  testWidgets('reports the chosen item', (tester) async {
    int? chosen;
    await tester.pumpLocalizedWidget(
      StylizedDropdown<int>(
        value: 1,
        items: items,
        onChanged: (value) => chosen = value,
      ),
    );

    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two').last);
    await tester.pumpAndSettle();

    expect(chosen, 2);
  });

  testWidgets('can hide its icon', (tester) async {
    await tester.pumpLocalizedWidget(
      const StylizedDropdown<int>(value: 1, items: items, showIcon: false),
    );

    expect(
      tester.widget<Visibility>(find.byType(Visibility)).visible,
      isFalse,
    );
  });

  testWidgets('shows its icon by default', (tester) async {
    await tester.pumpLocalizedWidget(
      const StylizedDropdown<int>(value: 1, items: items),
    );

    expect(tester.widget<Visibility>(find.byType(Visibility)).visible, isTrue);
  });

  testWidgets('a loading dropdown shows only a spinner', (tester) async {
    await tester.pumpLocalizedWidget(
      const LoadingSpinnerDropdown(color: Colors.red),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .color,
      Colors.red,
    );
    expect(
      tester
          .widget<DropdownButton<int>>(find.byType(DropdownButton<int>))
          .onChanged,
      isNull,
    );
  });
}
