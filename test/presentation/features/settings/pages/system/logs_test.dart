import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/features/settings/pages/system/logs.dart';

import '../../settings_test_helpers.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester, {String? logs}) async {
    final user = await registerUserWithSettings();
    dependencyLocator<StorageRepository>().logs = logs;
    await tester.pumpSettingsWidget(
      const LogSubPage(),
      mockSettingsCubit(SettingsState(user: user)),
      wrapInScaffold: false,
    );
  }

  // The page refreshes every second, so it must be removed before the end.
  Future<void> removePage(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  testWidgets('shows the newest log line first', (tester) async {
    await pumpPage(tester, logs: 'first\nsecond');

    expect(
      tester.getTopLeft(find.text('second')).dy,
      lessThan(tester.getTopLeft(find.text('first')).dy),
    );
    await removePage(tester);
  });

  testWidgets('says there are no logs', (tester) async {
    await pumpPage(tester);

    expect(find.text('There are no logs available'), findsOneWidget);
    await removePage(tester);
  });

  testWidgets('shows new logs within a second', (tester) async {
    await pumpPage(tester);

    dependencyLocator<StorageRepository>().logs = 'new line';
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('new line'), findsOneWidget);
    await removePage(tester);
  });

  group('BasicDividedListView', () {
    testWidgets('shows the fallback without items', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: BasicDividedListView(
            itemBuilder: (_, _) => const Text('item'),
            itemCount: 0,
            fallback: (_) => const Text('fallback'),
          ),
        ),
      );

      expect(find.text('fallback'), findsOneWidget);
    });

    testWidgets('divides the items', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BasicDividedListView(
            itemBuilder: (_, index) => Text('item $index'),
            itemCount: 3,
            fallback: (_) => const Text('fallback'),
          ),
        ),
      );

      expect(find.text('fallback'), findsNothing);
      expect(find.byType(Divider), findsNWidgets(2));
    });
  });
}
