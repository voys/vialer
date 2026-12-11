import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vialer/presentation/shared/widgets/suggestion_chip.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  testWidgets('shows the label and calls back when pressed', (tester) async {
    var selected = 0;
    await tester.pumpLocalizedWidget(
      SuggestionChip(
        icon: FontAwesomeIcons.phone,
        label: 'Call',
        onSelected: () => selected++,
      ),
    );

    expect(find.text('Call'), findsOneWidget);

    await tester.tap(find.text('Call'));

    expect(selected, 1);
  });
}
