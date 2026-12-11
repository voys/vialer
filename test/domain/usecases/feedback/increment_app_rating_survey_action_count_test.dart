import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/feedback/increment_app_rating_survey_action_count.dart';

import '../../../utils/dependency_locator.dart';

void main() {
  test('counts the first action', () async {
    final storage = await registerInMemoryStorage();

    IncrementAppRatingSurveyActionCountUseCase()();

    expect(storage.appRatingSurveyActionCount, 1);
  });

  test('adds an action to the count', () async {
    final storage = await registerInMemoryStorage();
    storage.appRatingSurveyActionCount = 19;

    IncrementAppRatingSurveyActionCountUseCase()();
    IncrementAppRatingSurveyActionCountUseCase()();

    expect(storage.appRatingSurveyActionCount, 21);
  });
}
