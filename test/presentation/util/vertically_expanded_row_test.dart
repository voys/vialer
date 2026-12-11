import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/util/vertically_expanded_row.dart';

void main() {
  testWidgets('stretches every child to the tallest child', (tester) async {
    const shortChild = Key('short');
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: VerticallyExpandedRow(
            children: [
              SizedBox(width: 10, height: 100),
              ColoredBox(
                key: shortChild,
                color: Color(0xFF000000),
                child: SizedBox(width: 10, height: 10),
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(shortChild)).height, 100);
  });

  testWidgets('builds without children', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: VerticallyExpandedRow(),
      ),
    );

    expect(find.byType(Row), findsOneWidget);
  });
}
