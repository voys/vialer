import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/feedback/survey/survey.dart';
import 'package:vialer/data/models/feedback/survey/survey_trigger.dart';
import 'package:vialer/domain/usecases/feedback/survey/get_app_rating_survey.dart';

void main() {
  const trigger = AfterAnAmountOfActionsOnAppLaunchTrigger();

  test('asks a single question with five answers in Dutch', () async {
    final survey = await GetAppRatingSurvey()(language: 'nl', trigger: trigger);

    expect(survey.id, SurveyId.appRating);
    expect(survey.language, 'nl');
    expect(survey.trigger, trigger);
    expect(survey.skipIntro, isTrue);
    expect(survey.questions.single.phrase, 'Wat vind je van de app?');
    expect(survey.questions.single.answers, [
      'Heel slecht',
      'Slecht',
      'Oké',
      'Goed',
      'Heel goed',
    ]);
  });

  test('asks a single question with five answers in English', () async {
    final survey = await GetAppRatingSurvey()(language: 'en', trigger: trigger);

    expect(survey.language, 'en');
    expect(survey.questions.single.phrase, 'What do you think of the app?');
    expect(survey.questions.single.answers, [
      'Very bad',
      'Bad',
      'Okay',
      'Good',
      'Very good',
    ]);
  });

  test('falls back to English for other languages', () async {
    final survey = await GetAppRatingSurvey()(language: 'de', trigger: trigger);

    expect(survey.questions.single.phrase, 'What do you think of the app?');
  });
}
