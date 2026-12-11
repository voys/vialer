import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/call/widgets/call_feedback/call_rating.dart';

import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  late List<double> ratings;

  setUp(() => ratings = []);

  testWidgets('shows the title and the labels at both ends of the scale', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(CallRating(onComplete: ratings.add));

    expect(find.text('How was the call quality?'), findsOneWidget);
    expect(find.text('Very poor'), findsOneWidget);
    expect(find.text('Very good'), findsOneWidget);
  });

  for (var stars = 1; stars <= 5; stars++) {
    testWidgets('tapping star $stars rates the call $stars', (tester) async {
      await tester.pumpLocalizedWidget(CallRating(onComplete: ratings.add));

      await tester.tap(
        find.byIcon(FontAwesomeIcons.solidStar.data).at(stars - 1),
      );

      expect(ratings, [stars.toDouble()]);
    });
  }

  testWidgets('labels each star for screen readers', (tester) async {
    await tester.pumpLocalizedWidget(CallRating(onComplete: ratings.add));

    final labels = tester
        .widgetList<Icon>(find.byIcon(FontAwesomeIcons.solidStar.data))
        .map((icon) => icon.semanticLabel);

    expect(labels, [
      'One star out of five',
      'Two stars out of five',
      'Three stars out of five',
      'Four stars out of five',
      'Five stars out of five',
    ]);
  });
}
