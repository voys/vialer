import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/user/brand.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/contacts_survey/contacts_survey.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/messages.i18n.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/brand_provider/widget.dart';

// The payloads below are the ones documented for the researchers, so a change
// here means the documentation needs updating too.
void main() {
  final survey = const Messages().main.survey;
  final contacts = const Messages().main.survey.contacts;
  final generic = const Messages().generic.button;

  late _FakeMetricsRepository metrics;
  late _FakeStorageRepository storage;

  setUp(() {
    metrics = _FakeMetricsRepository();
    storage = _FakeStorageRepository();
    dependencyLocator
      ..registerSingleton<MetricsRepository>(metrics)
      ..registerSingleton<StorageRepository>(storage);
  });

  tearDown(dependencyLocator.reset);

  Future<void> open(
    WidgetTester tester, {
    required bool inviteToCommunity,
  }) async {
    await tester.pumpWidget(
      _TestApp(
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => ContactsSurveyDialog.show(
              context,
              inviteToCommunity: inviteToCommunity,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // Buttons are upper case, because the test theme's platform is Android.
  Finder button(String text) => find.text(text.toUpperCase());

  Future<void> start(WidgetTester tester) =>
      tap(tester, button(survey.button.participate));

  Future<void> choose(
    WidgetTester tester,
    String option, {
    String button = '',
  }) async {
    await tap(tester, find.text(option));
    await tap(
      tester,
      find.text((button.isEmpty ? generic.next : button).toUpperCase()),
    );
  }

  Future<void> chooseOther(WidgetTester tester, String text) async {
    await tap(tester, find.text(contacts.other));
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
    await tap(tester, button(generic.next));
  }

  Future<void> tellUsMore(WidgetTester tester, [String? text]) async {
    if (text == null) return tap(tester, button(generic.skip));

    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
    await tap(tester, button(generic.next));
  }

  Future<void> close(WidgetTester tester) =>
      tap(tester, find.byTooltip(generic.close));

  void expectSingleEvent(String name, Map<String, Object> properties) {
    expect(metrics.events, hasLength(1));
    expect(metrics.events.single.name, name);
    expect(metrics.events.single.properties, properties);
  }

  group('Submitting', () {
    testWidgets('invited and joined, uses shared contacts', (tester) async {
      await open(tester, inviteToCommunity: true);
      await start(tester);
      await choose(tester, contacts.whoCalled.option2);
      await choose(tester, contacts.whyPersonalContacts.option1);
      await tellUsMore(
        tester,
        'Deze klant staat alleen in mijn telefoon, niet in de gedeelde '
        'contacten.',
      );
      await choose(tester, contacts.usesSharedContacts.yes);
      await choose(tester, contacts.lastSharedContactsCall.option1);
      await choose(tester, contacts.mayContact.yes);
      await choose(
        tester,
        survey.joinResearchPool.yes,
        button: survey.button.finish,
      );

      expect(find.text(survey.finished.joinedCommunity.title), findsOneWidget);

      await close(tester);

      expectSingleEvent('contacts-survey-submitted', {
        'invited-to-insights-community': true,
        'who-called': 2,
        'why-personal-contacts': 1,
        'tell-us-more':
            'Deze klant staat alleen in mijn telefoon, niet in de gedeelde '
            'contacten.',
        'uses-shared-contacts': 1,
        'last-shared-contacts-call': 1,
        'may-contact': 1,
        'join-insights-community': 1,
      });
      expect(storage.hasCompletedContactsSurvey, isTrue);
      expect(find.byType(ContactsSurveyDialog), findsNothing);
    });

    testWidgets(
      'not invited, typed an "Other" answer, skipped the open question, '
      "doesn't use shared contacts",
      (tester) async {
        await open(tester, inviteToCommunity: false);
        await start(tester);
        await chooseOther(tester, 'Een leverancier');
        await choose(tester, contacts.whyPersonalContacts.option3);
        await tellUsMore(tester);
        await choose(tester, contacts.usesSharedContacts.no);
        await choose(
          tester,
          contacts.mayContact.no,
          button: survey.button.finish,
        );

        expect(find.text(survey.finished.title), findsOneWidget);

        expectSingleEvent('contacts-survey-submitted', {
          'invited-to-insights-community': false,
          'who-called': 'Een leverancier',
          'why-personal-contacts': 3,
          'tell-us-more': 'skipped',
          'uses-shared-contacts': 2,
          'last-shared-contacts-call': 'not-applicable',
          'may-contact': 2,
        });
        expect(storage.hasCompletedContactsSurvey, isTrue);
      },
    );

    testWidgets(
      "invited but declined, typed an \"Other\" reason, doesn't know whether "
      'they use shared contacts',
      (tester) async {
        await open(tester, inviteToCommunity: true);
        await start(tester);
        await choose(tester, contacts.whoCalled.option1);
        await chooseOther(
          tester,
          'Ik wist niet dat we gedeelde contacten hadden',
        );
        await tellUsMore(
          tester,
          'Graag een uitleg in de app over gedeelde contacten.',
        );
        await choose(tester, contacts.usesSharedContacts.dontKnow);
        await choose(tester, contacts.mayContact.yes);
        await choose(
          tester,
          survey.joinResearchPool.no,
          button: survey.button.finish,
        );

        expect(find.text(survey.finished.title), findsOneWidget);

        expectSingleEvent('contacts-survey-submitted', {
          'invited-to-insights-community': true,
          'who-called': 1,
          'why-personal-contacts':
              'Ik wist niet dat we gedeelde contacten hadden',
          'tell-us-more': 'Graag een uitleg in de app over gedeelde contacten.',
          'uses-shared-contacts': 3,
          'last-shared-contacts-call': 'not-applicable',
          'may-contact': 1,
          'join-insights-community': 2,
        });
        expect(storage.hasCompletedContactsSurvey, isTrue);
      },
    );
  });

  group('Postponing on the intro', () {
    Future<void> expectPostponed(WidgetTester tester) async {
      expectSingleEvent('contacts-survey-postponed', {
        'invited-to-insights-community': true,
      });
      expect(storage.hasCompletedContactsSurvey, isFalse);
      expect(find.byType(ContactsSurveyDialog), findsNothing);
    }

    testWidgets('with "Not now"', (tester) async {
      await open(tester, inviteToCommunity: true);
      await tap(tester, button(contacts.showLater));

      await expectPostponed(tester);
    });

    testWidgets('with the close button', (tester) async {
      await open(tester, inviteToCommunity: true);
      await close(tester);

      await expectPostponed(tester);
    });

    testWidgets('with the back button', (tester) async {
      await open(tester, inviteToCommunity: true);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await expectPostponed(tester);
    });
  });

  group('Dismissing', () {
    testWidgets('with "Don\'t ask again" on the intro', (tester) async {
      await open(tester, inviteToCommunity: true);
      await tap(tester, button(contacts.dontShowAgain));

      expectSingleEvent('contacts-survey-dismissed', {
        'invited-to-insights-community': true,
      });
      expect(storage.hasCompletedContactsSurvey, isTrue);
      expect(find.byType(ContactsSurveyDialog), findsNothing);
    });

    testWidgets('with the close button after two questions', (tester) async {
      await open(tester, inviteToCommunity: false);
      await start(tester);
      await choose(tester, contacts.whoCalled.option1);
      await choose(tester, contacts.whyPersonalContacts.option4);
      await close(tester);

      expectSingleEvent('contacts-survey-dismissed', {
        'invited-to-insights-community': false,
        'who-called': 1,
        'why-personal-contacts': 4,
      });
      expect(storage.hasCompletedContactsSurvey, isTrue);
      expect(find.byType(ContactsSurveyDialog), findsNothing);
    });

    testWidgets(
      "with the close button after saying they don't use shared contacts",
      (tester) async {
        await open(tester, inviteToCommunity: false);
        await start(tester);
        await choose(tester, contacts.whoCalled.option1);
        await choose(tester, contacts.whyPersonalContacts.option1);
        await tellUsMore(tester);
        await choose(tester, contacts.usesSharedContacts.no);
        await close(tester);

        expectSingleEvent('contacts-survey-dismissed', {
          'invited-to-insights-community': false,
          'who-called': 1,
          'why-personal-contacts': 1,
          'tell-us-more': 'skipped',
          'uses-shared-contacts': 2,
          'last-shared-contacts-call': 'not-applicable',
        });
      },
    );
  });

  group('Saves each option as its 1-based position', () {
    Future<void> toWhyPersonalContacts(WidgetTester tester) async {
      await start(tester);
      await choose(tester, contacts.whoCalled.option1);
    }

    Future<void> toUsesSharedContacts(WidgetTester tester) async {
      await toWhyPersonalContacts(tester);
      await choose(tester, contacts.whyPersonalContacts.option1);
      await tellUsMore(tester);
    }

    Future<void> toLastSharedContactsCall(WidgetTester tester) async {
      await toUsesSharedContacts(tester);
      await choose(tester, contacts.usesSharedContacts.yes);
    }

    Future<void> toMayContact(WidgetTester tester) async {
      await toUsesSharedContacts(tester);
      await choose(tester, contacts.usesSharedContacts.no);
    }

    Future<void> toJoinCommunity(WidgetTester tester) async {
      await toMayContact(tester);
      await choose(tester, contacts.mayContact.yes);
    }

    final questions = [
      (
        key: 'who-called',
        reach: start,
        options: [
          contacts.whoCalled.option1,
          contacts.whoCalled.option2,
          contacts.whoCalled.option3,
          contacts.whoCalled.option4,
          contacts.whoCalled.option5,
        ],
      ),
      (
        key: 'why-personal-contacts',
        reach: toWhyPersonalContacts,
        options: [
          contacts.whyPersonalContacts.option1,
          contacts.whyPersonalContacts.option2,
          contacts.whyPersonalContacts.option3,
          contacts.whyPersonalContacts.option4,
          contacts.whyPersonalContacts.option5,
        ],
      ),
      (
        key: 'uses-shared-contacts',
        reach: toUsesSharedContacts,
        options: [
          contacts.usesSharedContacts.yes,
          contacts.usesSharedContacts.no,
          contacts.usesSharedContacts.dontKnow,
        ],
      ),
      (
        key: 'last-shared-contacts-call',
        reach: toLastSharedContactsCall,
        options: [
          contacts.lastSharedContactsCall.option1,
          contacts.lastSharedContactsCall.option2,
          contacts.lastSharedContactsCall.option3,
          contacts.lastSharedContactsCall.option4,
          contacts.lastSharedContactsCall.option5,
        ],
      ),
      (
        key: 'may-contact',
        reach: toMayContact,
        options: [contacts.mayContact.yes, contacts.mayContact.no],
      ),
      (
        key: 'join-insights-community',
        reach: toJoinCommunity,
        options: [survey.joinResearchPool.yes, survey.joinResearchPool.no],
      ),
    ];

    for (final question in questions) {
      final isLast = question.key == 'join-insights-community';

      for (final (index, option) in question.options.indexed) {
        testWidgets('${question.key}: ${index + 1}', (tester) async {
          await open(tester, inviteToCommunity: true);
          await question.reach(tester);
          await choose(
            tester,
            option,
            button: isLast ? survey.button.finish : '',
          );

          // Dismissing sends what was answered so far.
          if (!isLast) await close(tester);

          expect(metrics.events.single.properties![question.key], index + 1);
        });
      }
    }
  });

  group('Answering', () {
    FilledButton mainButton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byType(FilledButton));

    testWidgets('next is disabled until an option is chosen', (tester) async {
      await open(tester, inviteToCommunity: false);
      await start(tester);

      expect(mainButton(tester).onPressed, isNull);

      await tap(tester, find.text(contacts.whoCalled.option1));

      expect(mainButton(tester).onPressed, isNotNull);
    });

    testWidgets('next is disabled while "Other" has no text', (tester) async {
      await open(tester, inviteToCommunity: false);
      await start(tester);
      await tap(tester, find.text(contacts.other));

      expect(mainButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();

      expect(mainButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Een leverancier');
      await tester.pumpAndSettle();

      expect(mainButton(tester).onPressed, isNotNull);
    });

    testWidgets('"Other" text is trimmed', (tester) async {
      await open(tester, inviteToCommunity: false);
      await start(tester);
      await chooseOther(tester, '  Een leverancier  ');
      await close(tester);

      expect(
        metrics.events.single.properties!['who-called'],
        'Een leverancier',
      );
    });

    testWidgets(
      'choosing an option after typing an "Other" answer saves the option',
      (tester) async {
        await open(tester, inviteToCommunity: false);
        await start(tester);
        await tap(tester, find.text(contacts.other));
        await tester.enterText(find.byType(TextField), 'Een leverancier');
        await tester.pumpAndSettle();
        await choose(tester, contacts.whoCalled.option3);
        await close(tester);

        expect(metrics.events.single.properties!['who-called'], 3);
      },
    );

    testWidgets('only spaces in the open question counts as skipping', (
      tester,
    ) async {
      await open(tester, inviteToCommunity: false);
      await start(tester);
      await choose(tester, contacts.whoCalled.option1);
      await choose(tester, contacts.whyPersonalContacts.option1);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();
      await tap(tester, button(generic.skip));
      await close(tester);

      expect(metrics.events.single.properties!['tell-us-more'], 'skipped');
    });

    testWidgets('free-text fields ask to leave out names and numbers', (
      tester,
    ) async {
      await open(tester, inviteToCommunity: false);
      await start(tester);
      await tap(tester, find.text(contacts.other));

      expect(find.text(contacts.freeTextHint), findsOneWidget);

      await choose(tester, contacts.whoCalled.option1);
      await choose(tester, contacts.whyPersonalContacts.option1);

      expect(find.text(contacts.freeTextHint), findsOneWidget);
    });
  });
}

class _FakeMetricsRepository extends Fake implements MetricsRepository {
  final events = <({String name, Map<String, dynamic>? properties})>[];

  @override
  void track(String eventName, [Map<String, dynamic>? properties]) =>
      events.add((name: eventName, properties: properties));
}

class _FakeStorageRepository extends Fake implements StorageRepository {
  @override
  bool hasCompletedContactsSurvey = false;
}

class _TestApp extends StatelessWidget {
  _TestApp({required this.child});

  final Widget child;
  final _fakeUrl = Uri.parse('https://fake.url');

  @override
  Widget build(BuildContext context) {
    return BrandProvider(
      brand: Brand(
        identifier: 'vialer',
        appId: 'com.voipgrid.vialer',
        appName: 'Vialer',
        url: _fakeUrl,
        middlewareUrl: _fakeUrl,
        voipgridUrl: _fakeUrl,
        sipUrl: _fakeUrl,
        businessAvailabilityUrl: _fakeUrl,
        openingHoursBasicUrl: _fakeUrl,
        resgateUrl: _fakeUrl,
        privacyPolicyUrl: _fakeUrl,
        signUpUrl: null,
        availabilityServiceUrl: _fakeUrl,
        sharedContactsUrl: _fakeUrl,
        phoneNumberValidationUrl: _fakeUrl,
        featureAnnouncementsUrl: _fakeUrl,
        supportUrl: _fakeUrl,
        supportUrlNL: _fakeUrl,
      ),
      child: Builder(
        builder: (context) => MaterialApp(
          theme: context.brand.theme.themeData,
          localizationsDelegates: const [
            VialerLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: Center(child: child)),
        ),
      ),
    );
  }
}
