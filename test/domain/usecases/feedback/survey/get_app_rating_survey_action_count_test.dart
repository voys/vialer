import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/feedback/survey/get_app_rating_survey_action_count.dart';

import '../../../../utils/dependency_locator.dart';

void main() {
  test('is zero before any action', () async {
    await registerInMemoryStorage();

    expect(GetAppRatingSurveyActionCountUseCase()(), 0);
  });

  test('returns the stored count', () async {
    final storage = await registerInMemoryStorage();
    storage.appRatingSurveyActionCount = 7;

    expect(GetAppRatingSurveyActionCountUseCase()(), 7);
  });
}
