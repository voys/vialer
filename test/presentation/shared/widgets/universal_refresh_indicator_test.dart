import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/universal_refresh_indicator.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('refreshes when pulled down beside a non-scrollable child', (
    tester,
  ) async {
    var refreshed = 0;
    await tester.pumpLocalizedWidget(
      UniversalRefreshIndicator(
        onRefresh: () async => refreshed++,
        child: const Center(child: Text('content')),
      ),
    );

    expect(find.text('content'), findsOneWidget);

    await tester.flingFrom(const Offset(20, 100), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(refreshed, 1);
  });
}
