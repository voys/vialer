import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/nested_children.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('nests the parents in order around the last child', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      MultiWidgetParent(
        [
          (child) => KeyedSubtree(key: const Key('outer'), child: child),
          (child) => KeyedSubtree(key: const Key('inner'), child: child),
        ],
        const Text('last'),
      ),
    );

    expect(
      find.descendant(
        of: find.byKey(const Key('outer')),
        matching: find.byKey(const Key('inner')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('inner')),
        matching: find.text('last'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('gives later children the context of earlier ones', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      MultiWidgetParent(
        [
          (child) => DefaultTextStyle(
            style: const TextStyle(fontSize: 42),
            child: child,
          ),
          (_) => MultiWidgetChildWithDependencies(
            builder: (context) =>
                Text('${DefaultTextStyle.of(context).style.fontSize}'),
          ),
        ],
        const SizedBox(),
      ),
    );

    expect(find.text('42.0'), findsOneWidget);
  });

  test('requires at least one parent', () {
    expect(
      () => MultiWidgetParent(const [], const SizedBox()),
      throwsAssertionError,
    );
  });
}
