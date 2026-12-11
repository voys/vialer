import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/feedback/survey/question.dart';
import 'package:vialer/data/models/feedback/survey/survey.dart';
import 'package:vialer/data/models/feedback/survey/survey_trigger.dart';

Question _question({int answers = 5}) => Question(
  id: 1,
  phrase: 'How likely are you to recommend us?',
  answers: List.generate(answers, (i) => '${i + 1}'),
);

void main() {
  group('Question', () {
    test('requires exactly five answers', () {
      expect(_question, returnsNormally);
      expect(() => _question(answers: 4), throwsA(isA<AssertionError>()));
      expect(() => _question(answers: 6), throwsA(isA<AssertionError>()));
    });

    test('answers cannot be modified', () {
      expect(() => _question().answers.add('6'), throwsUnsupportedError);
    });
  });

  group('Survey', () {
    Survey survey(List<Question> questions) => Survey(
      id: SurveyId.appRating,
      trigger: const AfterAnAmountOfActionsOnAppLaunchTrigger(),
      language: 'en',
      questions: questions,
      skipIntro: true,
    );

    test('requires at least one question', () {
      expect(() => survey([_question()]), returnsNormally);
      expect(() => survey([]), throwsA(isA<AssertionError>()));
    });
  });
}
