import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/pages/full_screen_page.dart';
import 'package:vialer/presentation/shared/widgets/header.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('shows the title as header above the body', (tester) async {
    await tester.pumpLocalizedWidget(
      const FullScreenPage(title: 'Settings', body: Text('body')),
      wrapInScaffold: false,
    );

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.byType(Header)),
      findsOneWidget,
    );
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('body'), findsOneWidget);
  });
}
