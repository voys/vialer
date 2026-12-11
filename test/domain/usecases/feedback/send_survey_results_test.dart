import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/feedback/survey/survey.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/feedback/send_survey_results.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  test('tracks the survey results', () {
    SendSurveyResultsUseCase()(SurveyId.appRating, data: {'answer': 4});

    verify(metrics.track(argThat(endsWith('-survey')), {'answer': 4}));
  });

  test('keeps the capital in the event name so analytics stay continuous', () {
    SendSurveyResultsUseCase()(SurveyId.appRating, data: {'answer': 4});

    verify(metrics.track('app-Rating-survey', {'answer': 4}));
  });
}
