import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/feedback/survey/get_app_rating_survey_last_shown_time.dart';

import '../../../../utils/dependency_locator.dart';

void main() {
  test('is null when the survey was never shown', () async {
    await registerInMemoryStorage();

    expect(GetAppRatingSurveyLastShownTimeUseCase()(), isNull);
  });

  test('returns when the survey was shown', () async {
    final storage = await registerInMemoryStorage();
    final shownAt = DateTime.utc(2026, 11, 3, 14, 30);
    storage.appRatingSurveyShownTime = shownAt;

    expect(GetAppRatingSurveyLastShownTimeUseCase()(), shownAt);
  });
}
