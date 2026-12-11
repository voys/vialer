import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/feedback/call_problem.dart';
import 'package:vialer/presentation/features/call/widgets/call_feedback/select_audio_problems.dart';

import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  late List<List<CallAudioProblem>> submitted;

  setUp(() => submitted = []);

  Future<void> pumpSelectAudioProblems(WidgetTester tester) =>
      tester.pumpLocalizedWidget(
        SelectAudioProblems(onComplete: submitted.add),
      );

  Future<void> toggle(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
  }

  Future<void> done(WidgetTester tester) => tester.tap(find.text('NEXT'));

  testWidgets('offers every audio problem, none selected', (tester) async {
    await pumpSelectAudioProblems(tester);

    expect(find.text('What did you hear?'), findsOneWidget);
    for (final label in [
      'The audio was cutting out',
      'An echo',
      'A crackling sound',
      'Other person sounded robotic',
      'Other person was too quiet',
      'Other person was too loud',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byType(CheckboxListTile), findsNWidgets(6));
  });

  testWidgets('submits an empty list when nothing is selected', (
    tester,
  ) async {
    await pumpSelectAudioProblems(tester);

    await done(tester);

    expect(submitted, [isEmpty]);
  });

  testWidgets('submits the selected problems in a stable order', (
    tester,
  ) async {
    await pumpSelectAudioProblems(tester);

    await toggle(tester, 'Other person was too loud');
    await toggle(tester, 'The audio was cutting out');
    await done(tester);

    expect(submitted, [
      [CallAudioProblem.jitter, CallAudioProblem.tooLoud],
    ]);
  });

  testWidgets('leaves out problems that were deselected again', (
    tester,
  ) async {
    await pumpSelectAudioProblems(tester);

    await toggle(tester, 'An echo');
    await toggle(tester, 'A crackling sound');
    await toggle(tester, 'An echo');
    await done(tester);

    expect(submitted, [
      [CallAudioProblem.crackling],
    ]);
  });

  testWidgets('submits every problem when all are selected', (tester) async {
    await pumpSelectAudioProblems(tester);

    for (final checkbox in find.byType(Checkbox).evaluate().toList()) {
      await tester.tap(find.byWidget(checkbox.widget));
    }
    await tester.pump();
    await done(tester);

    expect(submitted, [CallAudioProblem.values]);
  });
}
