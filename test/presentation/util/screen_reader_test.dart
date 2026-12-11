import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/util/screen_reader.dart';

void main() {
  for (final accessibleNavigation in [true, false]) {
    testWidgets(
      'isUsingScreenReader is $accessibleNavigation when accessible '
      'navigation is $accessibleNavigation',
      (tester) async {
        late BuildContext context;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(accessibleNavigation: accessibleNavigation),
            child: Builder(
              builder: (c) {
                context = c;
                return const SizedBox();
              },
            ),
          ),
        );

        expect(context.isUsingScreenReader, accessibleNavigation);
      },
    );
  }
}
