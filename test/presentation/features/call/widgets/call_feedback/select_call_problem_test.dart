import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/feedback/call_problem.dart';
import 'package:vialer/presentation/features/call/widgets/call_feedback/select_call_problem.dart';

import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  const labels = {
    CallProblem.oneWayAudio: "Caller didn't hear me",
    CallProblem.noAudio: "I couldn't hear anything",
    CallProblem.audioProblem: 'There was a problem with the audio',
    CallProblem.endedUnexpectedly: 'The call ended unexpectedly',
    CallProblem.somethingElse: 'Something else',
  };

  testWidgets('offers every problem', (tester) async {
    await tester.pumpLocalizedWidget(SelectCallProblem(onComplete: (_) {}));

    expect(find.text('What was wrong?'), findsOneWidget);
    for (final label in labels.values) {
      expect(find.text(label), findsOneWidget);
    }
    expect(labels.keys, containsAll(CallProblem.values));
  });

  for (final MapEntry(key: problem, value: label) in labels.entries) {
    testWidgets('tapping "$label" selects ${problem.name}', (tester) async {
      final selected = <CallProblem>[];
      await tester.pumpLocalizedWidget(
        SelectCallProblem(onComplete: selected.add),
      );

      await tester.tap(find.text(label));

      expect(selected, [problem]);
    });
  }
}
