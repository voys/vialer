import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/feedback/survey/survey.dart';
import 'package:vialer/data/models/feedback/survey/survey_trigger.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/user/get_logged_in_user.dart';
import 'package:vialer/presentation/features/survey/controllers/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../onboarding/helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const inAppReviewChannel = MethodChannel('dev.britannio.in_app_review');

  late MockMetricsRepository metrics;
  late List<String> inAppReviewCalls;
  late bool inAppReviewAvailable;

  setUp(() async {
    final storage = await registerOnboardingDependencies();
    storage.user = TestFactory.user();
    metrics = dependencyLocator<MetricsRepository>() as MockMetricsRepository;

    inAppReviewCalls = [];
    inAppReviewAvailable = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(inAppReviewChannel, (call) async {
          inAppReviewCalls.add(call.method);
          return call.method == 'isAvailable' ? inAppReviewAvailable : null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(inAppReviewChannel, null),
    );
  });

  Future<SurveyCubit> createCubit({String language = 'en'}) async {
    final cubit = SurveyCubit(
      language: language,
      id: SurveyId.appRating,
      trigger: const AfterAnAmountOfActionsOnAppLaunchTrigger(),
    );
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  ShowQuestion questionState(SurveyCubit cubit) => cubit.state as ShowQuestion;

  test('starts out loading the survey', () {
    final cubit = SurveyCubit(
      language: 'en',
      id: SurveyId.appRating,
      trigger: const AfterAnAmountOfActionsOnAppLaunchTrigger(),
    );
    addTearDown(cubit.close);

    expect(cubit.state, const LoadingSurvey());
  });

  test('skips the intro and shows the only question of app rating', () async {
    final state = questionState(await createCubit());

    expect(state.question.phrase, 'What do you think of the app?');
    expect(state.survey!.questions.single, state.question);
    expect(state.answer, isNull);
    expect(state.previous, isNull);
  });

  test('shows the question in Dutch', () async {
    final state = questionState(await createCubit(language: 'nl'));

    expect(state.question.phrase, 'Wat vind je van de app?');
  });

  test('falls back to English for other languages', () async {
    final state = questionState(await createCubit(language: 'de'));

    expect(state.question.phrase, 'What do you think of the app?');
  });

  group('answerQuestion', () {
    test('selects the answer', () async {
      final cubit = await createCubit();

      cubit.answerQuestion(2);

      expect(questionState(cubit).answer, 2);
    });

    test('changes the answer', () async {
      final cubit = await createCubit();

      cubit
        ..answerQuestion(2)
        ..answerQuestion(4);

      expect(questionState(cubit).answer, 4);
    });

    test('deselects the answer when it is chosen again', () async {
      final cubit = await createCubit();

      cubit
        ..answerQuestion(2)
        ..answerQuestion(2);

      expect(questionState(cubit).answer, isNull);
    });
  });

  test('previous stays on the first question', () async {
    final cubit = await createCubit();
    final state = cubit.state;

    cubit.previous();

    expect(cubit.state, state);
  });

  group('next on the last question', () {
    test('thanks the user', () async {
      final cubit = await createCubit();

      cubit
        ..answerQuestion(4)
        ..next();

      expect(cubit.state, isA<ShowThankYou>());
    });

    test('sends the rating, one higher than the answer index', () async {
      final cubit = await createCubit();

      cubit
        ..answerQuestion(2)
        ..next();

      verify(metrics.track(any, {'rating': 3})).called(1);
    });

    test('sends the results as an app-Rating-survey event', () async {
      final cubit = await createCubit();

      cubit
        ..answerQuestion(2)
        ..next();

      verify(metrics.track('app-Rating-survey', any)).called(1);
    });

    test('requests an app store review for a rating of 4', () async {
      final cubit = await createCubit();

      cubit
        ..answerQuestion(3)
        ..next();
      await pumpEventQueue();

      expect(inAppReviewCalls, ['isAvailable', 'requestReview']);
    });

    test('does not request a review for a rating of 3', () async {
      final cubit = await createCubit();

      cubit
        ..answerQuestion(2)
        ..next();
      await pumpEventQueue();

      expect(inAppReviewCalls, isEmpty);
    });

    test('does not request a review without an answer', () async {
      final cubit = await createCubit();

      cubit.next();
      await pumpEventQueue();

      expect(inAppReviewCalls, isEmpty);
    });

    test('does not request a review when reviewing is unavailable', () async {
      inAppReviewAvailable = false;
      final cubit = await createCubit();

      cubit
        ..answerQuestion(4)
        ..next();
      await pumpEventQueue();

      expect(inAppReviewCalls, ['isAvailable']);
    });
  });

  test('setDontShowThisAgain stops showing surveys', () async {
    final cubit = await createCubit();

    await cubit.setDontShowThisAgain(true);

    expect(
      GetLoggedInUserUseCase()().settings.get(AppSetting.showSurveys),
      isFalse,
    );
  });

  test('setDontShowThisAgain false shows surveys again', () async {
    final cubit = await createCubit();

    await cubit.setDontShowThisAgain(true);
    await cubit.setDontShowThisAgain(false);

    expect(
      GetLoggedInUserUseCase()().settings.get(AppSetting.showSurveys),
      isTrue,
    );
  });
}
