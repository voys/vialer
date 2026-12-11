import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/feedback/survey/survey.dart';
import 'package:vialer/data/models/feedback/survey/survey_trigger.dart';
import 'package:vialer/domain/usecases/feedback/survey/get_survey.dart';

void main() {
  test('returns the app rating survey', () async {
    const trigger = AfterAnAmountOfActionsOnAppLaunchTrigger();

    final survey = await GetSurveyUseCase()(
      SurveyId.appRating,
      language: 'nl',
      trigger: trigger,
    );

    expect(survey.id, SurveyId.appRating);
    expect(survey.language, 'nl');
    expect(survey.trigger, trigger);
  });
}
