import '../models.dart';
import 'content/factual_data.dart';

// أسئلة واقعية موسّعة: تريفيا وصحّ/غلط وسؤال اليوم pools منفصلة.
// النصوص القديمة اللي فيها أخطاء مؤكدة ما تعاودتش؛ التفاصيل والمصادر
// موثقة في docs/content_500.md.

TriviaQuestion _toTrivia(FactualQuestion question) =>
    TriviaQuestion(question.text, question.options, question.answer);

final List<TriviaQuestion> triviaQuestions = [
  for (final question in factualTriviaQuestions) _toTrivia(question),
];

final List<(String, bool)> trueFalseQuestions = [
  for (final question in factualTrueFalseQuestions)
    (
      question.text,
      question.options[question.answer] == 'صحيح',
    ),
];

final List<TriviaQuestion> dailyQuestionPool = [
  for (final question in factualDailyQuestions) _toTrivia(question),
];

/// أسئلة «سؤال اليوم»: pool مستقل، يتختار حسب التاريخ.
List<TriviaQuestion> triviaQuestionsList() => triviaQuestions;
List<(String, bool)> trueFalseQuestionsList() => trueFalseQuestions;
List<TriviaQuestion> dailyQuestions() => dailyQuestionPool;
