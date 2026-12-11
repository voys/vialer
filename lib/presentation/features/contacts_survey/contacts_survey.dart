import 'dart:async';
import 'dart:math';

import 'package:chopper/chopper.dart' hide JsonConverter;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/API/util.dart';
import '../../../data/repositories/legacy/storage.dart';
import '../../../dependency_locator.dart';
import '../../../domain/usecases/user/get_brand.dart';
import '../../../global.dart';
import '../../resources/localizations.dart';
import '../../resources/theme.dart';
import '../../shared/widgets/caller.dart';
import '../../util/circular_graphic.dart';
import '../../util/conditional_capitalization.dart';
import '../../util/loggable.dart';

/// Temporary survey (MVIALER-337) about why people call from their personal
/// contacts. Shown once the call screen closes after a call that was started
/// from personal contacts, until the user completes or declines it.
class ContactsSurveyTriggerer extends StatefulWidget {
  const ContactsSurveyTriggerer({required this.child, super.key});

  final Widget child;

  @override
  State<ContactsSurveyTriggerer> createState() =>
      _ContactsSurveyTriggererState();
}

class _ContactsSurveyTriggererState extends State<ContactsSurveyTriggerer>
    with Loggable {
  final _storage = dependencyLocator<StorageRepository>();

  var _isPending = false;

  bool get _isMainPageOnTop => ModalRoute.isCurrentOf(context) ?? false;

  Future<void> _onCallFinished(CallerState state) async {
    if (state is! FinishedCalling || state.origin != CallOrigin.contacts) {
      logger.info(
        'Not showing contacts survey, call origin: '
        '${state is FinishedCalling ? state.origin : state.runtimeType}',
      );
      return;
    }

    if (_isPending || _storage.hasCompletedContactsSurvey) {
      logger.info(
        'Not showing contacts survey, pending: $_isPending, completed: '
        '${_storage.hasCompletedContactsSurvey}',
      );
      return;
    }

    _isPending = true;

    try {
      if (!await _shouldShowContactsSurvey()) return;

      final shouldInvite = _shouldInviteToVoysInsightsCommunity();

      // The call screen, and possibly the call rating dialog, are still on
      // top, so wait until the user is back on the main page.
      final giveUpAt = DateTime.now().add(const Duration(minutes: 5));

      logger.info('Waiting for the main page to show the contacts survey');

      while (mounted && !_isMainPageOnTop) {
        if (DateTime.now().isAfter(giveUpAt)) {
          logger.info('Gave up waiting for the main page');
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }

      final invite = await shouldInvite;

      if (!mounted ||
          !_isMainPageOnTop ||
          context.read<CallerCubit>().state.isInCall) {
        logger.info(
          'Not showing contacts survey, mounted: $mounted, '
          'main page on top: ${mounted && _isMainPageOnTop}',
        );
        return;
      }

      logger.info('Showing contacts survey, invite: $invite');
      await ContactsSurveyDialog.show(context, inviteToCommunity: invite);
    } finally {
      _isPending = false;
    }
  }

  Future<bool> _shouldShowContactsSurvey() async {
    try {
      final client = ChopperClient(
        baseUrl: Uri.https(GetBrand()().featureAnnouncementsUrl.host),
        converter: JsonConverter(),
        interceptors: [
          const AuthorizationInterceptor(onlyModernAuth: true),
          ...globalInterceptors,
        ],
      );

      final response = await client
          .get<Map<String, dynamic>, Map<String, dynamic>>(
            Uri.parse('/appssupport/contacts-survey/should-show'),
          )
          .timeout(const Duration(seconds: 3));

      client.dispose();

      logger.info(
        'Contacts survey show check: ${response.statusCode} ${response.body}',
      );

      return response.isSuccessful && response.body?['should_show'] == true;
    } on Exception catch (e) {
      logger.warning('Unable to check whether to show the contacts survey: $e');
      return false;
    }
  }

  Future<bool> _shouldInviteToVoysInsightsCommunity() async {
    try {
      final client = ChopperClient(
        baseUrl: Uri.https(GetBrand()().featureAnnouncementsUrl.host),
        converter: JsonConverter(),
        interceptors: [
          const AuthorizationInterceptor(onlyModernAuth: true),
          ...globalInterceptors,
        ],
      );

      final response = await client
          .get<Map<String, dynamic>, Map<String, dynamic>>(
            Uri.parse('/appssupport/voys-insights-community/should-invite'),
          )
          .timeout(const Duration(seconds: 10));

      client.dispose();

      logger.info(
        'Voys Insights Community invite check: ${response.statusCode} '
        '${response.body}',
      );

      return response.isSuccessful && response.body?['should_invite'] == true;
    } on Exception catch (e) {
      logger.warning('Unable to check the Voys Insights Community invite: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CallerCubit, CallerState>(
      listenWhen: (previous, current) =>
          previous is! FinishedCalling && current is FinishedCalling,
      listener: (_, state) => unawaited(_onCallFinished(state)),
      child: widget.child,
    );
  }
}

enum _Page {
  intro,
  whoCalled,
  whyPersonalContacts,
  tellUsMore,
  usesSharedContacts,
  lastSharedContactsCall,
  mayContact,
  joinCommunity,
  thankYou,
}

class ContactsSurveyDialog extends StatefulWidget {
  const ContactsSurveyDialog._({required this.inviteToCommunity});

  final bool inviteToCommunity;

  static Future<void> show(
    BuildContext context, {
    required bool inviteToCommunity,
  }) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        ContactsSurveyDialog._(inviteToCommunity: inviteToCommunity),
  );

  @override
  State<ContactsSurveyDialog> createState() => _ContactsSurveyDialogState();
}

class _ContactsSurveyDialogState extends State<ContactsSurveyDialog> {
  final _storage = dependencyLocator<StorageRepository>();

  var _index = 0;

  /// One value per question: the 1-based index of the chosen option, matching
  /// the order in the questionnaire, the text the user entered, [_skipped]
  /// when the user chose to skip it, or [_notApplicable] when an earlier answer
  /// made it irrelevant.
  final _answers = <String, Object>{};

  static const _skipped = 'skipped';
  static const _notApplicable = 'not-applicable';

  List<_Page> get _pages => [
    _Page.intro,
    _Page.whoCalled,
    _Page.whyPersonalContacts,
    _Page.tellUsMore,
    _Page.usesSharedContacts,
    if (_answers['last-shared-contacts-call'] != _notApplicable)
      _Page.lastSharedContactsCall,
    _Page.mayContact,
    if (widget.inviteToCommunity) _Page.joinCommunity,
    _Page.thankYou,
  ];

  _Page get _page => _pages[_index];

  List<_Page> get _questions => _pages
      .where((page) => page != _Page.intro && page != _Page.thankYou)
      .toList();

  bool get _isOnLastQuestion => _page == _questions.last;

  void _next() => setState(() => _index++);

  void _answer(String key, Object answer) {
    _answers[key] = answer;

    // Asking when they last called via shared contacts is redundant after
    // they said they don't use them, or don't know (options 2 and 3).
    if (_page == _Page.usesSharedContacts) {
      if (answer == 2 || answer == 3) {
        _answers['last-shared-contacts-call'] = _notApplicable;
      } else {
        _answers.remove('last-shared-contacts-call');
      }
    }

    if (_isOnLastQuestion) _submit();

    _next();
  }

  Map<String, Object> get _properties => {
    'invited-to-insights-community': widget.inviteToCommunity,
    ..._answers,
  };

  void _submit() {
    _storage.hasCompletedContactsSurvey = true;
    track('contacts-survey-submitted', _properties);
  }

  /// Leaving once the questions have started never brings the survey back.
  void _dismiss() {
    _storage.hasCompletedContactsSurvey = true;
    track('contacts-survey-dismissed', _properties);
    Navigator.of(context).pop();
  }

  /// Shows the survey again after the next call from personal contacts.
  void _postpone() {
    track('contacts-survey-postponed', _properties);
    Navigator.of(context).pop();
  }

  /// Closing on the intro isn't a firm no, so it only postpones the survey.
  void _close() => switch (_page) {
    _Page.intro => _postpone(),
    _Page.thankYou => Navigator.of(context).pop(),
    _ => _dismiss(),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.brandTheme.colors;
    final isFinished = _page == _Page.thankYou;

    // The app theme doesn't set a color scheme, so without this the radio
    // buttons and focused text fields use Material's default purple instead
    // of the brand color.
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: colors.primary,
          onPrimary: colors.onPrimary,
        ),
      ),
      child: PopScope(
        canPop: isFinished,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close();
        },
        child: Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          clipBehavior: Clip.antiAlias,
          // A fixed size keeps the dialog from jumping between pages. It only
          // shrinks when the keyboard needs the room.
          child: LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              width: double.infinity,
              height: min(
                MediaQuery.sizeOf(context).height * 0.9,
                constraints.maxHeight,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          layoutBuilder: (current, previous) => Stack(
                            fit: StackFit.expand,
                            children: [...previous, ?current],
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(_page),
                            child: _buildPage(context),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton(
                            onPressed: _close,
                            tooltip: context.msg.generic.button.close,
                            color: colors.grey4,
                            visualDensity: VisualDensity.compact,
                            icon: const FaIcon(
                              FontAwesomeIcons.xmark,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _StepBar(
                    reached: switch (_page) {
                      _Page.intro => 0,
                      _Page.thankYou => _questions.length,
                      _ => _questions.indexOf(_page) + 1,
                    },
                    total: _questions.length,
                    isOnQuestion: _questions.contains(_page),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(BuildContext context) {
    final strings = context.msg.main.survey;
    final contacts = strings.contacts;

    return switch (_page) {
      _Page.intro => _Intro(
        onParticipate: _next,
        onShowLater: _postpone,
        onDontShowAgain: _dismiss,
      ),
      _Page.whoCalled => _ChoiceQuestion(
        key: ValueKey(_page),
        title: contacts.whoCalled.title,
        options: [
          contacts.whoCalled.option1,
          contacts.whoCalled.option2,
          contacts.whoCalled.option3,
          contacts.whoCalled.option4,
          contacts.whoCalled.option5,
        ],
        hasOther: true,
        onAnswered: (answer) => _answer('who-called', answer),
      ),
      _Page.whyPersonalContacts => _ChoiceQuestion(
        key: ValueKey(_page),
        title: contacts.whyPersonalContacts.title,
        subtitle: contacts.whyPersonalContacts.description,
        options: [
          contacts.whyPersonalContacts.option1,
          contacts.whyPersonalContacts.option2,
          contacts.whyPersonalContacts.option3,
          contacts.whyPersonalContacts.option4,
          contacts.whyPersonalContacts.option5,
        ],
        hasOther: true,
        onAnswered: (answer) => _answer('why-personal-contacts', answer),
      ),
      _Page.tellUsMore => _OpenQuestion(
        key: ValueKey(_page),
        title: contacts.tellUsMore.title,
        subtitle: contacts.tellUsMore.description,
        onAnswered: (text) {
          _answers['tell-us-more'] = text.isEmpty ? _skipped : text;
          _next();
        },
      ),
      _Page.usesSharedContacts => _ChoiceQuestion(
        key: ValueKey(_page),
        title: contacts.usesSharedContacts.title,
        options: [
          contacts.usesSharedContacts.yes,
          contacts.usesSharedContacts.no,
          contacts.usesSharedContacts.dontKnow,
        ],
        onAnswered: (answer) => _answer('uses-shared-contacts', answer),
      ),
      _Page.lastSharedContactsCall => _ChoiceQuestion(
        key: ValueKey(_page),
        title: contacts.lastSharedContactsCall.title,
        options: [
          contacts.lastSharedContactsCall.option1,
          contacts.lastSharedContactsCall.option2,
          contacts.lastSharedContactsCall.option3,
          contacts.lastSharedContactsCall.option4,
          contacts.lastSharedContactsCall.option5,
        ],
        onAnswered: (answer) => _answer('last-shared-contacts-call', answer),
      ),
      _Page.mayContact => _ChoiceQuestion(
        key: ValueKey(_page),
        title: contacts.mayContact.title,
        subtitle: contacts.mayContact.description,
        options: [contacts.mayContact.yes, contacts.mayContact.no],
        isLast: _isOnLastQuestion,
        onAnswered: (answer) => _answer('may-contact', answer),
      ),
      _Page.joinCommunity => _ChoiceQuestion(
        key: ValueKey(_page),
        title: strings.joinResearchPool.title,
        subtitle: strings.joinResearchPool.description,
        options: [
          strings.joinResearchPool.yes,
          strings.joinResearchPool.no,
        ],
        isLast: _isOnLastQuestion,
        onAnswered: (answer) => _answer('join-insights-community', answer),
      ),
      _Page.thankYou => _ThankYou(
        joinedCommunity: _answers['join-insights-community'] == 1,
      ),
    };
  }
}

/// One segment per question, filled up to and including the current one.
class _StepBar extends StatelessWidget {
  const _StepBar({
    required this.reached,
    required this.total,
    required this.isOnQuestion,
  });

  final int reached;
  final int total;
  final bool isOnQuestion;

  @override
  Widget build(BuildContext context) {
    final colors = context.brandTheme.colors;

    return Semantics(
      label: isOnQuestion
          ? context.msg.main.survey.question.title(reached, total)
          : null,
      child: ExcludeSemantics(
        child: Row(
          spacing: 2,
          children: [
            for (var i = 0; i < total; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 4,
                  color: i < reached ? colors.primary : colors.grey1,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Centers [content] above [actions], which stay at the bottom of the dialog
/// on every page.
class _PageLayout extends StatefulWidget {
  const _PageLayout({required this.content, required this.actions});

  final Widget content;
  final List<Widget> actions;

  @override
  State<_PageLayout> createState() => _PageLayoutState();
}

class _PageLayoutState extends State<_PageLayout> {
  final _scrollController = ScrollController();
  double? _viewportHeight;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// The dialog only gets shorter while the keyboard opens, which happens over
  /// several frames after the text field has already been scrolled into view.
  /// Following it down keeps the whole field visible above the actions.
  bool _onScrollMetricsChanged(ScrollMetricsNotification notification) {
    // Multiline text fields have a scrollable of their own.
    if (notification.depth != 0) return false;

    final height = notification.metrics.viewportDimension;
    final previousHeight = _viewportHeight;
    _viewportHeight = height;

    if (previousHeight != null &&
        height < previousHeight &&
        _scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: _onScrollMetricsChanged,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(child: widget.content),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          // Full width, so the main button looks the same on every page.
          child: FilledButtonTheme(
            data: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: context.brandTheme.colors.buttonBackground,
                foregroundColor:
                    context.brandTheme.colors.raisedColoredButtonText,
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: widget.actions,
            ),
          ),
        ),
      ],
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.onParticipate,
    required this.onShowLater,
    required this.onDontShowAgain,
  });

  final VoidCallback onParticipate;
  final VoidCallback onShowLater;
  final VoidCallback onDontShowAgain;

  @override
  Widget build(BuildContext context) {
    final strings = context.msg.main.survey;
    final grey = context.brandTheme.colors.grey4;
    final declineStyle = TextButton.styleFrom(foregroundColor: grey);

    return _PageLayout(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularGraphic(FontAwesomeIcons.addressBook),
          const Gap(24),
          Text(
            strings.contacts.intro,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const Gap(12),
          Text(
            strings.contacts.introPrivacy,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic),
          ),
          const Gap(24),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              FaIcon(FontAwesomeIcons.clock, size: 13, color: grey),
              Text(
                strings.contacts.introNote,
                style: TextStyle(fontSize: 14, color: grey),
              ),
            ],
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: onParticipate,
          child: Text(
            strings.button.participate.toUpperCaseIfAndroid(context),
          ),
        ),
        const Gap(8),
        // Both ways to decline get equal, quiet weight side by side, so "later"
        // and "never" read as a pair below the one main action. Centered as a
        // group, so labels of different lengths don't look lopsided.
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: TextButton(
                onPressed: onShowLater,
                style: declineStyle,
                child: Text(
                  strings.contacts.showLater.toUpperCaseIfAndroid(context),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            Container(
              width: 1,
              height: 16,
              color: context.brandTheme.colors.grey1,
            ),
            Flexible(
              child: TextButton(
                onPressed: onDontShowAgain,
                style: declineStyle,
                child: Text(
                  strings.contacts.dontShowAgain.toUpperCaseIfAndroid(context),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuestionScaffold extends StatelessWidget {
  const _QuestionScaffold({
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onAction,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final String action;
  final VoidCallback? onAction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _PageLayout(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Keeps the title clear of the close button in the corner.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const Gap(8),
            Text(subtitle!, textAlign: TextAlign.center),
          ],
          const Gap(16),
          child,
        ],
      ),
      actions: [
        FilledButton(
          onPressed: onAction,
          child: Text(action.toUpperCaseIfAndroid(context)),
        ),
      ],
    );
  }
}

class _ChoiceQuestion extends StatefulWidget {
  const _ChoiceQuestion({
    required this.title,
    required this.options,
    required this.onAnswered,
    this.subtitle,
    this.hasOther = false,
    this.isLast = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<String> options;

  /// Adds an "Other, namely:" option, with a text field, after [options].
  final bool hasOther;
  final bool isLast;

  /// Called with the 1-based index of the chosen option, or with the text the
  /// user entered when they chose "Other".
  final ValueChanged<Object> onAnswered;

  @override
  State<_ChoiceQuestion> createState() => _ChoiceQuestionState();
}

class _ChoiceQuestionState extends State<_ChoiceQuestion> {
  int? _answer;
  final _other = TextEditingController();

  int get _otherIndex => widget.options.length + 1;

  bool get _isOtherChosen => widget.hasOther && _answer == _otherIndex;

  bool get _canContinue =>
      _answer != null && (!_isOtherChosen || _other.text.trim().isNotEmpty);

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contacts = context.msg.main.survey.contacts;
    final options = [
      ...widget.options,
      if (widget.hasOther) contacts.other,
    ];

    return _QuestionScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      action: widget.isLast
          ? context.msg.main.survey.button.finish
          : context.msg.generic.button.next,
      onAction: _canContinue
          ? () => widget.onAnswered(
              _isOtherChosen ? _other.text.trim() : _answer!,
            )
          : null,
      child: RadioGroup<int>(
        groupValue: _answer,
        onChanged: (answer) => setState(() => _answer = answer),
        child: Column(
          children: [
            for (final (index, option) in options.indexed)
              RadioListTile<int>(
                value: index + 1,
                title: Text(option, style: const TextStyle(fontSize: 16)),
                visualDensity: VisualDensity.compact,
                contentPadding: EdgeInsets.zero,
              ),
            if (_isOtherChosen)
              TextField(
                controller: _other,
                autofocus: true,
                maxLength: 200,
                buildCounter:
                    (
                      _, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                textCapitalization: TextCapitalization.sentences,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                // Flutter only scrolls the caret's line into view; this
                // reveals the rest of the field below it.
                scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  helperText: contacts.freeTextHint,
                  helperMaxLines: 2,
                ),
                onChanged: (_) => setState(() {}),
              ),
          ],
        ),
      ),
    );
  }
}

class _OpenQuestion extends StatefulWidget {
  const _OpenQuestion({
    required this.title,
    required this.subtitle,
    required this.onAnswered,
    super.key,
  });

  final String title;
  final String subtitle;
  final ValueChanged<String> onAnswered;

  @override
  State<_OpenQuestion> createState() => _OpenQuestionState();
}

class _OpenQuestionState extends State<_OpenQuestion> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _QuestionScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      action: _text.text.trim().isEmpty
          ? context.msg.generic.button.skip
          : context.msg.generic.button.next,
      onAction: () => widget.onAnswered(_text.text.trim()),
      child: TextField(
        controller: _text,
        minLines: 3,
        maxLines: 6,
        // Stays below the 1000 character limit we assert on metrics properties.
        maxLength: 1000,
        textCapitalization: TextCapitalization.sentences,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        // Flutter only scrolls the caret's line into view; this reveals the
        // rest of the field below it, counter included.
        scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          helperText: context.msg.main.survey.contacts.freeTextHint,
          helperMaxLines: 2,
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}

class _ThankYou extends StatefulWidget {
  const _ThankYou({required this.joinedCommunity});

  final bool joinedCommunity;

  @override
  State<_ThankYou> createState() => _ThankYouState();
}

class _ThankYouState extends State<_ThankYou>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  final _graphicKey = GlobalKey();
  final _stackKey = GlobalKey();
  Offset? _burstOrigin;

  late final _confetti = _Confetto.burst(Random(), count: 90);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }

    if (_controller.isDismissed) {
      // The burst starts at the party horn, which is only laid out after the
      // first frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _burstOrigin = _centerOfGraphic();
        unawaited(_controller.forward());
      });
    }
  }

  Offset? _centerOfGraphic() {
    final graphic = _graphicKey.currentContext?.findRenderObject();
    final stack = _stackKey.currentContext?.findRenderObject();
    if (graphic is! RenderBox || stack is! RenderBox) return null;

    return graphic.localToGlobal(
      graphic.size.center(Offset.zero),
      ancestor: stack,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finished = context.msg.main.survey.finished;
    final colors = context.brandTheme.colors;

    return Stack(
      key: _stackKey,
      fit: StackFit.expand,
      children: [
        _PageLayout(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                key: _graphicKey,
                scale: CurvedAnimation(
                  parent: _controller,
                  curve: const Interval(0, 0.3, curve: Curves.elasticOut),
                ),
                child: const CircularGraphic(FontAwesomeIcons.partyHorn),
              ),
              const Gap(24),
              Text(
                widget.joinedCommunity
                    ? finished.joinedCommunity.title
                    : finished.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Gap(8),
              Text(
                widget.joinedCommunity
                    ? finished.joinedCommunity.description
                    : finished.description,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: Navigator.of(context).pop,
              child: Text(
                context.msg.generic.button.close.toUpperCaseIfAndroid(context),
              ),
            ),
          ],
        ),
        IgnorePointer(
          child: CustomPaint(
            painter: _ConfettiPainter(
              progress: _controller,
              origin: () => _burstOrigin,
              confetti: _confetti,
              colors: [
                colors.primary,
                colors.primaryLight,
                colors.green1,
                colors.answeredElsewhere,
                colors.settingsBadge,
                const Color(0xFFFFC83D),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A single piece of confetti, described by its launch so its position can be
/// derived from the elapsed time alone.
class _Confetto {
  const _Confetto({
    required this.velocity,
    required this.size,
    required this.seed,
    required this.rotation,
    required this.spin,
    required this.tumble,
    required this.sway,
    required this.isRound,
  });

  /// Launches confetti upwards in a wide cone, as if out of a party horn.
  factory _Confetto._random(Random random) {
    final angle = -pi / 2 + (random.nextDouble() - 0.5) * pi * 0.8;
    final speed = 450 + random.nextDouble() * 650;

    return _Confetto(
      velocity: Offset.fromDirection(angle, speed),
      size: Size(5 + random.nextDouble() * 4, 8 + random.nextDouble() * 6),
      seed: random.nextInt(1 << 16),
      rotation: random.nextDouble() * pi * 2,
      spin: (random.nextDouble() - 0.5) * 16,
      tumble: 6 + random.nextDouble() * 10,
      sway: 10 + random.nextDouble() * 30,
      isRound: random.nextDouble() < 0.25,
    );
  }

  static List<_Confetto> burst(Random random, {required int count}) =>
      List.generate(count, (_) => _Confetto._random(random));

  static const _drag = 2.2;
  static const _gravity = 380.0;

  final Offset velocity;
  final Size size;
  final int seed;
  final double rotation;
  final double spin;

  /// How fast it flips over, which makes it flutter like paper.
  final double tumble;
  final double sway;
  final bool isRound;

  Offset positionAt(double seconds) {
    final travelled = (1 - exp(-_drag * seconds)) / _drag;

    return Offset(
      velocity.dx * travelled + sin(seconds * 4 + seed) * sway * seconds,
      velocity.dy * travelled + 0.5 * _gravity * seconds * seconds,
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.progress,
    required this.origin,
    required this.confetti,
    required this.colors,
  }) : super(repaint: progress);

  final AnimationController progress;
  final Offset? Function() origin;
  final List<_Confetto> confetti;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final start = origin();
    if (start == null || !progress.isAnimating) return;

    final seconds = progress.value * progress.duration!.inMilliseconds / 1000;
    final opacity = (1 - Curves.easeIn.transform(progress.value)).clamp(
      0.0,
      1.0,
    );
    final paint = Paint();

    for (final confetto in confetti) {
      final position = start + confetto.positionAt(seconds);
      paint.color = colors[confetto.seed % colors.length].withValues(
        alpha: opacity,
      );

      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(confetto.rotation + confetto.spin * seconds)
        ..scale(1, cos(confetto.tumble * seconds));

      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: confetto.size.width,
        height: confetto.isRound ? confetto.size.width : confetto.size.height,
      );

      if (confetto.isRound) {
        canvas.drawOval(rect, paint);
      } else {
        canvas.drawRect(rect, paint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.confetti != confetti || oldDelegate.colors != colors;
}
