import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/feedback/call_problem.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/presentation/features/call/widgets/call_feedback/call_feedback.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';
import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  late StorageRepository storage;
  late List<CallFeedbackResult> readyResults;
  late int finishedCount;

  setUp(() async {
    storage = await registerInMemoryStorage(user: TestFactory.user());
    readyResults = [];
    finishedCount = 0;
  });

  Future<void> pumpCallFeedback(
    WidgetTester tester, {
    int? positiveRatingThreshold,
  }) => tester.pumpLocalizedWidget(
    positiveRatingThreshold != null
        ? CallFeedback(
            onFeedbackReady: readyResults.add,
            onUserFinishedFeedbackProcess: () => finishedCount++,
            positiveRatingThreshold: positiveRatingThreshold,
          )
        : CallFeedback(
            onFeedbackReady: readyResults.add,
            onUserFinishedFeedbackProcess: () => finishedCount++,
          ),
  );

  Future<void> rate(WidgetTester tester, int stars) async {
    await tester.tap(
      find.byIcon(FontAwesomeIcons.solidStar.data).at(stars - 1),
    );
    await tester.pump();
  }

  Future<void> disposeAndFlushTimers(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets('starts by asking for a rating', (tester) async {
    await pumpCallFeedback(tester);

    expect(find.text('How was the call quality?'), findsOneWidget);
    expect(find.byIcon(FontAwesomeIcons.solidStar.data), findsNWidgets(5));

    await disposeAndFlushTimers(tester);
  });

  group('a positive rating', () {
    for (final stars in [4, 5]) {
      testWidgets('of $stars stars finishes the feedback right away', (
        tester,
      ) async {
        await pumpCallFeedback(tester);

        await rate(tester, stars);

        expect(readyResults, [
          CallFeedbackResult(
            rating: stars.toDouble(),
            problem: null,
            audioProblems: null,
          ),
        ]);
        expect(finishedCount, 1);

        await disposeAndFlushTimers(tester);
      });
    }

    testWidgets('respects a custom threshold', (tester) async {
      await pumpCallFeedback(tester, positiveRatingThreshold: 3);

      await rate(tester, 3);

      expect(readyResults.single.rating, 3);
      expect(finishedCount, 1);

      await disposeAndFlushTimers(tester);
    });
  });

  group('a negative rating', () {
    for (final stars in [1, 2, 3]) {
      testWidgets('of $stars stars asks what was wrong', (tester) async {
        await pumpCallFeedback(tester);

        await rate(tester, stars);

        expect(find.text('What was wrong?'), findsOneWidget);
        expect(readyResults, isEmpty);
        expect(finishedCount, 0);

        await disposeAndFlushTimers(tester);
      });
    }

    testWidgets('just below a custom threshold asks what was wrong', (
      tester,
    ) async {
      await pumpCallFeedback(tester, positiveRatingThreshold: 5);

      await rate(tester, 4);

      expect(find.text('What was wrong?'), findsOneWidget);

      await disposeAndFlushTimers(tester);
    });
  });

  group('selecting a problem', () {
    testWidgets('other than audio submits and thanks the user', (
      tester,
    ) async {
      await pumpCallFeedback(tester);
      await rate(tester, 2);

      await tester.tap(find.text("I couldn't hear anything"));
      await tester.pump();

      expect(readyResults, [
        const CallFeedbackResult(
          rating: 2,
          problem: CallProblem.noAudio,
          audioProblems: null,
        ),
      ]);
      expect(find.text('Thank you!'), findsOneWidget);
      expect(finishedCount, 0);

      await tester.pump(const Duration(seconds: 2));

      expect(finishedCount, 1);

      await disposeAndFlushTimers(tester);
    });

    testWidgets('audio asks which audio problems occurred', (tester) async {
      await pumpCallFeedback(tester);
      await rate(tester, 1);

      await tester.tap(find.text('There was a problem with the audio'));
      await tester.pump();

      expect(find.text('What did you hear?'), findsOneWidget);
      expect(readyResults, isEmpty);

      await disposeAndFlushTimers(tester);
    });

    testWidgets('audio problems are submitted with the rating and problem', (
      tester,
    ) async {
      await pumpCallFeedback(tester);
      await rate(tester, 1);
      await tester.tap(find.text('There was a problem with the audio'));
      await tester.pump();

      await tester.tap(find.text('An echo'));
      await tester.tap(find.text('Other person was too loud'));
      await tester.pump();
      await tester.tap(find.text('NEXT'));
      await tester.pump();

      expect(readyResults, [
        const CallFeedbackResult(
          rating: 1,
          problem: CallProblem.audioProblem,
          audioProblems: [CallAudioProblem.echo, CallAudioProblem.tooLoud],
        ),
      ]);
      expect(find.text('Thank you!'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));

      expect(finishedCount, 1);

      await disposeAndFlushTimers(tester);
    });
  });

  group('auto dismissal', () {
    testWidgets('finishes after 10 seconds without a rating', (tester) async {
      await pumpCallFeedback(tester);

      await tester.pump(const Duration(seconds: 9));
      expect(finishedCount, 0);

      await tester.pump(const Duration(seconds: 1));
      expect(finishedCount, 1);
      expect(readyResults, isEmpty);
    });

    testWidgets('does not happen for screen reader users', (tester) async {
      storage.isUsingScreenReader = true;
      await pumpCallFeedback(tester);

      await tester.pump(const Duration(seconds: 11));

      expect(finishedCount, 0);
    });

    testWidgets('does not happen once the user is giving feedback', (
      tester,
    ) async {
      await pumpCallFeedback(tester);
      await rate(tester, 2);

      await tester.pump(const Duration(seconds: 11));

      expect(finishedCount, 0);
      expect(find.text('What was wrong?'), findsOneWidget);
    });

    testWidgets('is cancelled when the feedback is closed early', (
      tester,
    ) async {
      await pumpCallFeedback(tester);

      await disposeAndFlushTimers(tester);

      expect(finishedCount, 0);
    });
  });
}
