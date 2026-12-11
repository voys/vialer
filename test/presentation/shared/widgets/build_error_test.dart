import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/shared/widgets/build_error.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('says a rendering error occurred', (tester) async {
    await tester.pumpLocalizedWidget(const BuildError());

    expect(find.text('A rendering error occurred!'), findsOneWidget);
  });
}
