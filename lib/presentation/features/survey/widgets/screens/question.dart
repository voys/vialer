import 'package:dartx/dartx.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/util/conditional_capitalization.dart';

import '../../../../../../data/models/feedback/survey/question.dart';
import '../../../../../../data/models/feedback/survey/survey.dart';
import '../../../../resources/localizations.dart';
import '../../controllers/cubit.dart';

class QuestionScreen extends StatelessWidget {
  const QuestionScreen({
    required this.question,
    required this.survey,
    this.answer,
    super.key,
  });

  final Question question;
  final Survey survey;
  final int? answer;

  void _changeAnswer(BuildContext context, int index) {
    context.read<SurveyCubit>().answerQuestion(index);
  }

  void _previous(BuildContext context) {
    context.read<SurveyCubit>().previous();
  }

  void _next(BuildContext context) {
    context.read<SurveyCubit>().next();
  }

  @override
  Widget build(BuildContext context) {
    final isLastQuestion =
        survey.questions.indexOf(question) == survey.questions.length - 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _QuestionHeader(
          index: survey.questions.indexOf(question),
          total: survey.questions.length,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          child: Text(
            question.phrase,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: question.answers
                .mapIndexed(
                  (index, phrase) => Expanded(
                    child: _Choice(
                      selected: index == answer,
                      beforeSelected: index < (answer ?? -1),
                      extreme:
                          index == 0 || index == question.answers.length - 1,
                      hasSelection: answer != null,
                      onPressed: () => _changeAnswer(context, index),
                      value: Text((index + 1).toString()),
                      label: Text(phrase),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (survey.questions.length > 1)
              TextButton(
                onPressed: survey.questions.indexOf(question) != 0
                    ? () => _previous(context)
                    : null,
                child: Text(
                  context.msg.generic.button.previous.toUpperCaseIfAndroid(
                    context,
                  ),
                ),
              ),
            TextButton(
              onPressed: () => _next(context),
              child: Text(
                isLastQuestion
                    ? context.msg.generic.button.done.toUpperCaseIfAndroid(
                        context,
                      )
                    : context.msg.generic.button.next.toUpperCaseIfAndroid(
                        context,
                      ),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
      ],
    );
  }
}

class _QuestionHeader extends StatelessWidget {
  const _QuestionHeader({
    required this.index,
    required this.total,
  });

  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.brandTheme.colors.primary,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(4),
          topRight: Radius.circular(4),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Text(
        context.msg.main.survey.question.title(index + 1, total),
        style: TextStyle(
          fontSize: 14,
          color: context.brandTheme.colors.onPrimary,
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.beforeSelected,
    required this.extreme,
    required this.hasSelection,
    required this.onPressed,
    required this.value,
    required this.label,
  });

  final bool selected;
  final bool beforeSelected;
  final bool extreme;
  final bool hasSelection;

  final VoidCallback onPressed;

  final Widget value;
  final Widget label;

  @override
  Widget build(BuildContext context) {
    const duration = Duration(milliseconds: 150);
    const curve = Curves.decelerate;
    final highlighted = selected || beforeSelected;

    return Column(
      children: [
        InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: duration,
            curve: curve,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: highlighted ? Theme.of(context).primaryColor : null,
              border: Border.all(
                color: highlighted
                    ? context.brandTheme.colors.grey4.withValues(alpha: 0)
                    : context.brandTheme.colors.grey4,
              ),
            ),
            padding: const EdgeInsets.all(12),
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: curve,
              style: DefaultTextStyle.of(context).style.copyWith(
                color: highlighted ? context.brandTheme.colors.onPrimary : null,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              child: value,
            ),
          ),
        ),
        const SizedBox(height: 4),
        AnimatedOpacity(
          duration: duration,
          curve: curve,
          opacity: (extreme && !hasSelection) || selected ? 1 : 0,
          child: DefaultTextStyle.merge(
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
            ),
            child: label,
          ),
        ),
      ],
    );
  }
}
