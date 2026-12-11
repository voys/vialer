import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/feedback/reset_app_rating_survey_action_count.dart';

import '../../../utils/dependency_locator.dart';

void main() {
  test('resets the count to zero', () async {
    final storage = await registerInMemoryStorage();
    storage.appRatingSurveyActionCount = 25;

    ResetAppRatingSurveyActionCountUseCase()();

    expect(storage.appRatingSurveyActionCount, 0);
  });
}
