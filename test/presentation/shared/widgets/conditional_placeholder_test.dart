import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/conditional_placeholder.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  group('ConditionalPlaceholder', () {
    for (final (showPlaceholder, shown, hidden) in [
      (true, 'placeholder', 'child'),
      (false, 'child', 'placeholder'),
    ]) {
      testWidgets('shows only the $shown when showPlaceholder is '
          '$showPlaceholder', (tester) async {
        await tester.pumpLocalizedWidget(
          ConditionalPlaceholder(
            showPlaceholder: showPlaceholder,
            placeholder: const Text('placeholder'),
            child: const Text('child'),
          ),
        );

        expect(find.text(shown), findsOneWidget);
        expect(find.text(hidden), findsNothing);
      });
    }
  });

  group('Warning', () {
    testWidgets('shows the icon, title, description and children', (
      tester,
    ) async {
      await tester.pumpLocalizedWidget(
        const Warning(
          icon: Icon(Icons.warning),
          title: Text('title'),
          description: Text('description'),
          children: [Text('extra')],
        ),
      );

      expect(find.byIcon(Icons.warning), findsOneWidget);
      expect(find.text('title'), findsOneWidget);
      expect(find.text('description'), findsOneWidget);
      expect(find.text('extra'), findsOneWidget);
    });

    testWidgets('scrolls instead of overflowing in a short space', (
      tester,
    ) async {
      await tester.pumpLocalizedWidget(
        const SizedBox(
          height: 100,
          child: Warning(
            icon: Icon(Icons.warning),
            title: Text('title'),
            description: Text('description'),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });

  testWidgets('LoadingIndicator shows a spinner with title and description', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      const LoadingIndicator(
        title: Text('Loading'),
        description: Text('Please wait'),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading'), findsOneWidget);
    expect(find.text('Please wait'), findsOneWidget);
  });
}
