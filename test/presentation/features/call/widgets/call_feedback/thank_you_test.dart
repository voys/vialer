import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/features/call/widgets/call_feedback/thank_you.dart';

import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('thanks the user and completes after 2 seconds', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpLocalizedWidget(ThankYou(onComplete: () => completed++));

    expect(find.text('Thank you!'), findsOneWidget);
    expect(find.text('Feedback sent, thank you!'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1999));
    expect(completed, 0);

    await tester.pump(const Duration(milliseconds: 1));
    expect(completed, 1);
  });
}
