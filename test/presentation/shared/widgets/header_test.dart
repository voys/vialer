import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/header.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  Future<double> pumpAtWidth(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpLocalizedWidget(const Header('Title'));

    return tester.widget<Text>(find.text('Title')).style!.fontSize!;
  }

  testWidgets('shows the text', (tester) async {
    await tester.pumpLocalizedWidget(const Header('Title'));

    expect(find.text('Title'), findsOneWidget);
  });

  testWidgets('scales the font with narrow screens', (tester) async {
    expect(
      await pumpAtWidth(tester, 300),
      closeTo(300 / (411 * 1.04) * 28, 0.01),
    );
  });

  testWidgets('stops growing the font on wide screens', (tester) async {
    expect(await pumpAtWidth(tester, 1000), closeTo(28 / 1.04, 0.01));
  });

  testWidgets('never scales up with the text scale setting', (tester) async {
    await tester.pumpLocalizedWidget(
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(2)),
        child: Header('Title'),
      ),
    );

    final context = tester.element(find.text('Title'));

    expect(MediaQuery.textScalerOf(context).scale(10), 10);
  });

  testWidgets('keeps a smaller text scale setting', (tester) async {
    await tester.pumpLocalizedWidget(
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(0.5)),
        child: Header('Title'),
      ),
    );

    final context = tester.element(find.text('Title'));

    expect(MediaQuery.textScalerOf(context).scale(10), 5);
  });
}
