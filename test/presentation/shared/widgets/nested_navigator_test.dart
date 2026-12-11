import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/nested_navigator.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  Widget page(String name, {String? next}) => Builder(
    builder: (context) => Column(
      children: [
        Text(name),
        if (next != null)
          TextButton(
            onPressed: () => Navigator.of(context).pushNamed(next),
            child: Text('to $next'),
          ),
      ],
    ),
  );

  testWidgets('shows the first route by default', (tester) async {
    await tester.pumpLocalizedWidget(
      NestedNavigator(
        routes: {
          'a': (_, _) => page('A'),
          'b': (_, _) => page('B'),
        },
      ),
    );

    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsNothing);
  });

  testWidgets('shows the initial route when given', (tester) async {
    await tester.pumpLocalizedWidget(
      NestedNavigator(
        initialRoute: 'b',
        routes: {
          'a': (_, _) => page('A'),
          'b': (_, _) => page('B'),
        },
      ),
    );

    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('passes route arguments to the builder', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpLocalizedWidget(
      NestedNavigator(
        navigatorKey: navigatorKey,
        routes: {
          'a': (_, _) => page('A'),
          'b': (_, arguments) => page('B $arguments'),
        },
      ),
    );

    navigatorKey.currentState!.pushNamed('b', arguments: 42);
    await tester.pumpAndSettle();

    expect(find.text('B 42'), findsOneWidget);
  });

  testWidgets('pops its own route on back', (tester) async {
    await tester.pumpLocalizedWidget(
      NestedNavigator(
        routes: {
          'a': (_, _) => page('A', next: 'b'),
          'b': (_, _) => page('B'),
        },
      ),
    );
    await tester.tap(find.text('to b'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsNothing);
  });

  testWidgets('asks onWillPop when going back', (tester) async {
    var asked = 0;
    await tester.pumpLocalizedWidget(
      NestedNavigator(
        onWillPop: () async {
          asked++;
          return true;
        },
        routes: {
          'a': (_, _) => page('A', next: 'b'),
          'b': (_, _) => page('B'),
        },
      ),
    );
    await tester.tap(find.text('to b'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(asked, 1);
  });

  testWidgets('pops a nested navigator on back', (tester) async {
    await tester.pumpLocalizedWidget(
      NestedNavigator(
        routes: {
          'outer': (_, _) => SizedBox(
            height: 300,
            child: NestedNavigator(
              routes: {
                'x': (_, _) => page('X', next: 'y'),
                'y': (_, _) => page('Y'),
              },
            ),
          ),
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('to y'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('X'), findsOneWidget);
  });
}
