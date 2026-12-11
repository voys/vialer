import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/feedback/mark_now_as_app_rating_survey_shown.dart';

import '../../../utils/dependency_locator.dart';

void main() {
  test('stores now as the time the survey was shown', () async {
    final storage = await registerInMemoryStorage();
    final before = DateTime.now();

    MarkNowAsAppRatingSurveyShownUseCase()();

    final shownAt = storage.appRatingSurveyShownTime!;
    expect(
      shownAt.isBefore(before.subtract(const Duration(seconds: 1))),
      isFalse,
    );
    expect(shownAt.isAfter(DateTime.now()), isFalse);
  });
}
