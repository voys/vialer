import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/stylized_button.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  Color textColor(WidgetTester tester) => tester
      .widget<AnimatedDefaultTextStyle>(
        find
            .ancestor(
              of: find.text('Log in'),
              matching: find.byType(AnimatedDefaultTextStyle),
            )
            .first,
      )
      .style
      .color!;

  testWidgets('shows its child', (tester) async {
    await tester.pumpLocalizedWidget(
      StylizedButton.raised(onPressed: () {}, child: const Text('Log in')),
    );

    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('calls onPressed when tapped', (tester) async {
    var presses = 0;
    await tester.pumpLocalizedWidget(
      StylizedButton.outline(
        onPressed: () => presses++,
        child: const Text('Log in'),
      ),
    );

    await tester.tap(find.text('Log in'));

    expect(presses, 1);
  });

  testWidgets('is greyed out and not tappable without onPressed', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      StylizedButton.raised(child: const Text('Log in')),
    );

    expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    expect(textColor(tester), const Color(0xFF555555));
  });

  testWidgets('shows a spinner next to the child while loading', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      StylizedButton.raised(
        onPressed: () {},
        isLoading: true,
        child: const Text('Log in'),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('shows no spinner when not loading', (tester) async {
    await tester.pumpLocalizedWidget(
      StylizedButton.raised(onPressed: () {}, child: const Text('Log in')),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('still calls onPressed while loading', (tester) async {
    var presses = 0;
    await tester.pumpLocalizedWidget(
      StylizedButton.raised(
        onPressed: () => presses++,
        isLoading: true,
        child: const Text('Log in'),
      ),
    );

    await tester.tap(find.text('Log in'));

    expect(presses, 1);
  });

  group('text color', () {
    testWidgets('a colored raised button uses the brand colors', (
      tester,
    ) async {
      final context = await tester.pumpLocalizedWidget(
        StylizedButton.raised(
          onPressed: () {},
          colored: true,
          child: const Text('Log in'),
        ),
      );

      expect(
        textColor(tester),
        context.brand.theme.colors.raisedColoredButtonText,
      );
    });

    testWidgets('a plain raised button uses the dark primary color', (
      tester,
    ) async {
      final context = await tester.pumpLocalizedWidget(
        StylizedButton.raised(onPressed: () {}, child: const Text('Log in')),
      );

      expect(textColor(tester), Theme.of(context).primaryColorDark);
    });

    testWidgets('a plain outline button is white', (tester) async {
      await tester.pumpLocalizedWidget(
        StylizedButton.outline(onPressed: () {}, child: const Text('Log in')),
      );

      expect(textColor(tester), Colors.white);
    });

    testWidgets('a colored outline button uses the primary color', (
      tester,
    ) async {
      final context = await tester.pumpLocalizedWidget(
        StylizedButton.outline(
          onPressed: () {},
          colored: true,
          child: const Text('Log in'),
        ),
      );

      expect(textColor(tester), Theme.of(context).primaryColor);
    });
  });

  testWidgets('the factories pass on the key', (tester) async {
    const key = Key('button');
    await tester.pumpLocalizedWidget(
      StylizedButton.raised(key: key, child: const Text('Log in')),
    );

    expect(find.byKey(key), findsOneWidget);
  });

  testWidgets('uses the given margin', (tester) async {
    await tester.pumpLocalizedWidget(
      StylizedButton.raised(
        margin: const EdgeInsets.all(3),
        child: const Text('Log in'),
      ),
    );

    final padding = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(StylizedButton),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(padding.padding, const EdgeInsets.all(3));
  });
}
