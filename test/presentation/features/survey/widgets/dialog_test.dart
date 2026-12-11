import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/feedback/survey/survey.dart';
import 'package:vialer/data/models/feedback/survey/survey_trigger.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/survey/widgets/dialog.dart';
import 'package:vialer/presentation/features/survey/widgets/screens/question.dart';
import 'package:vialer/presentation/features/survey/widgets/screens/thank_you.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../../onboarding/helpers.dart';

void main() {
  const inAppReviewChannel = MethodChannel('dev.britannio.in_app_review');

  late MockMetricsRepository metrics;
  late List<String> inAppReviewCalls;

  setUp(() async {
    final storage = await registerOnboardingDependencies();
    storage.user = TestFactory.user();
    metrics = dependencyLocator<MetricsRepository>() as MockMetricsRepository;
    inAppReviewCalls = [];
  });

  Future<void> showSurvey(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      inAppReviewChannel,
      (call) async {
        inAppReviewCalls.add(call.method);
        return call.method == 'isAvailable' ? true : null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        inAppReviewChannel,
        null,
      ),
    );
    await tester.pumpLocalizedWidget(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => SurveyDialog.show(
            context,
            SurveyId.appRating,
            trigger: const AfterAnAmountOfActionsOnAppLaunchTrigger(),
          ),
          child: const Text('open'),
        ),
      ),
      locale: locale,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> rate(WidgetTester tester, int rating) async {
    await tester.tap(find.text('$rating'));
    await tester.pumpAndSettle();
  }

  Future<void> tapDone(WidgetTester tester) async {
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();
  }

  testWidgets('asks to rate the app right away', (tester) async {
    await showSurvey(tester);

    expect(find.byType(QuestionScreen), findsOneWidget);
    expect(find.text('Question 1/1'), findsOneWidget);
    expect(find.text('What do you think of the app?'), findsOneWidget);
    for (var rating = 1; rating <= 5; rating++) {
      expect(find.text('$rating'), findsOneWidget);
    }
    expect(find.text('DONE'), findsOneWidget);
  });

  testWidgets('has no previous button for a single question', (tester) async {
    await showSurvey(tester);

    expect(find.text('PREVIOUS'), findsNothing);
  });

  testWidgets('asks in the language of the app', (tester) async {
    await showSurvey(tester, locale: const Locale('nl'));

    expect(find.text('Wat vind je van de app?'), findsOneWidget);
  });

  testWidgets('sends the rating and thanks the user', (tester) async {
    await showSurvey(tester);

    await rate(tester, 2);
    await tapDone(tester);

    verify(metrics.track(any, {'rating': 2})).called(1);
    expect(find.byType(ThankYouScreen), findsOneWidget);
    expect(find.text('Thank you for your feedback!'), findsOneWidget);
  });

  testWidgets('sends the last chosen rating', (tester) async {
    await showSurvey(tester);

    await rate(tester, 2);
    await rate(tester, 4);
    await tapDone(tester);

    verify(metrics.track(any, {'rating': 4})).called(1);
  });

  testWidgets('choosing the same rating again clears it', (tester) async {
    await showSurvey(tester);

    await rate(tester, 4);
    await rate(tester, 4);
    await tapDone(tester);

    verify(metrics.track(any, {'rating': null})).called(1);
    expect(inAppReviewCalls, isNot(contains('requestReview')));
  });

  testWidgets('asks for a store review after a good rating', (tester) async {
    await showSurvey(tester);

    await rate(tester, 4);
    await tapDone(tester);

    expect(inAppReviewCalls, contains('requestReview'));
  });

  testWidgets('does not ask for a store review after a poor rating', (
    tester,
  ) async {
    await showSurvey(tester);

    await rate(tester, 3);
    await tapDone(tester);

    expect(inAppReviewCalls, isNot(contains('requestReview')));
  });

  testWidgets('closes after thanking the user', (tester) async {
    await showSurvey(tester);

    await rate(tester, 5);
    await tapDone(tester);
    await tester.tap(find.text('CLOSE'));
    await tester.pumpAndSettle();

    expect(find.byType(SurveyDialog), findsNothing);
  });
}
