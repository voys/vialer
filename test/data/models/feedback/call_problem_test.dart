import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/feedback/call_problem.dart';

void main() {
  test('toShortString is the problem name', () {
    for (final problem in CallProblem.values) {
      expect(problem.toShortString(), problem.name);
    }
    expect(CallProblem.oneWayAudio.toShortString(), 'oneWayAudio');
  });

  test('toShortString is the audio problem name', () {
    for (final problem in CallAudioProblem.values) {
      expect(problem.toShortString(), problem.name);
    }
    expect(CallAudioProblem.tooQuiet.toShortString(), 'tooQuiet');
  });

  test('a fresh feedback result has no answers', () {
    final result = CallFeedbackResult.fresh();

    expect(result.rating, isNull);
    expect(result.problem, isNull);
    expect(result.audioProblems, isNull);
  });
}
