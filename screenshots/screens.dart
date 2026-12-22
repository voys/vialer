import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart' show CallSessionState;
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:recase/recase.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/colltacts/colltact_tab.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/feedback/call_problem.dart';
import 'package:vialer/data/models/feedback/survey/survey.dart';
import 'package:vialer/data/models/feedback/survey/survey_trigger.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/relations/events/colleague_list_did_change.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/business_availability/controllers/temporary_redirect/cubit.dart';
import 'package:vialer/presentation/features/business_availability/pages/temporary_redirect/page.dart';
import 'package:vialer/presentation/features/call/call_page.dart';
import 'package:vialer/presentation/features/call/widgets/call_feedback/call_feedback.dart';
import 'package:vialer/presentation/features/call/widgets/call_feedback/select_call_problem.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/expanded_list.dart';
import 'package:vialer/presentation/features/colltacts/pages/colltacts_page.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/widget.dart';
import 'package:vialer/presentation/features/colltacts/widgets/edit_shared_contact/page.dart';
import 'package:vialer/presentation/features/contacts_survey/contacts_survey.dart';
import 'package:vialer/presentation/features/dialer/dialer_page.dart';
import 'package:vialer/presentation/features/main_page.dart';
import 'package:vialer/presentation/features/onboarding/controllers/cubit.dart';
import 'package:vialer/presentation/features/onboarding/pages/login/login_page.dart';
import 'package:vialer/presentation/features/onboarding/widgets/page.dart';
import 'package:vialer/presentation/features/recent/recent_calls_page.dart';
import 'package:vialer/presentation/features/recent/widgets/popup_menu.dart';
import 'package:vialer/presentation/features/settings/pages/client.dart';
import 'package:vialer/presentation/features/settings/pages/settings.dart';
import 'package:vialer/presentation/features/settings/pages/sprint_review_demo.dart';
import 'package:vialer/presentation/features/settings/widgets/settings_button.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/change_password.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/link/sub_page.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/mobile_number.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/outgoing_number.dart';
import 'package:vialer/presentation/features/survey/widgets/dialog.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/controllers/user_availability_status_builder/cubit.dart';
import 'package:vialer/presentation/shared/pages/caller/confirm/confirm_page.dart';
import 'package:vialer/presentation/shared/widgets/app_update_checker/release_notes_dialog.dart';
import 'package:vialer/presentation/shared/widgets/connectivity_alert.dart';
import 'package:vialer/presentation/shared/widgets/notice/widget.dart';
import 'package:vialer/presentation/shared/widgets/stylized_switch.dart';

import 'demo_data.dart';
import 'src/demo_app.dart';
import 'src/fakes.dart';
import 'src/navigation_shell.dart';

/// One image in every set, named after its file.
class Screenshot {
  const Screenshot(this.name, this.build, {this.then, this.platform});

  final String name;
  final Widget Function(Locale locale) build;

  /// The only platform it is taken on, for what the other platform doesn't
  /// have.
  final TargetPlatform? platform;

  /// What to tap or type once the screen has settled, for what is only
  /// reached that way, such as a dialog.
  final Future<void> Function(WidgetTester tester)? then;
}

/// In the order the stores show them.
final screenshots = [
  const Screenshot('dialer', _dialing),
  Screenshot(
    'dialer_empty',
    (locale) => DemoApp(locale: locale, home: const _Dialer()),
  ),
  Screenshot(
    'dialer_outgoing_number',
    _dialing,
    then: (tester) => tester.tap(find.byIcon(FontAwesomeIcons.solidPhone.data)),
  ),
  Screenshot(
    'dialer_all_outgoing_numbers',
    _dialing,
    then: (tester) async {
      await tester.tap(find.byIcon(FontAwesomeIcons.solidPhone.data));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ExpandedList),
          matching: find.byType(ElevatedButton),
        ),
      );
    },
  ),
  Screenshot(
    'dialer_confirm_without_voip',
    _dialing,
    then: (tester) async => unawaited(
      Navigator.of(tester.element(find.byType(DialerPage))).push(
        ConfirmPageRoute(
          destination: DemoData.dialing,
          origin: CallOrigin.dialer,
        ),
      ),
    ),
  ),
  Screenshot(
    'dialer_no_permission',
    (locale) => DemoApp(
      locale: locale,
      callerState: const NoPermission(dontAskAgain: false),
      home: const _Dialer(),
    ),
    platform: TargetPlatform.android,
  ),
  Screenshot('call', (locale) => _call(locale, DemoData.ongoingCall)),
  Screenshot(
    'call_calling',
    (locale) => DemoApp(
      locale: locale,
      callerState: StartingCall(
        origin: CallOrigin.contacts,
        voip: DemoData.outgoingCall,
      ),
      home: const CallPage(),
    ),
  ),
  Screenshot(
    'call_muted_on_headset',
    (locale) => _call(locale, DemoData.mutedCallOnHeadset),
  ),
  Screenshot(
    'call_audio_route',
    (locale) => _call(locale, DemoData.mutedCallOnHeadset),
    then: (tester) => tester.tap(find.byIcon(FontAwesomeIcons.bluetooth.data)),
  ),
  Screenshot('call_on_hold', (locale) => _call(locale, DemoData.callOnHold)),
  Screenshot(
    'call_poor_connection',
    (locale) => _call(locale, DemoData.callOnPoorConnection),
  ),
  Screenshot(
    'call_connection_details',
    (locale) => _call(locale, DemoData.callOnPoorConnection),
    then: (tester) => tester.tap(
      find.byIcon(FontAwesomeIcons.triangleExclamation.data),
    ),
  ),
  Screenshot(
    'call_keypad',
    (locale) => _call(locale, DemoData.ongoingCall),
    then: (tester) => tester.tap(find.byIcon(Icons.dialpad)),
  ),
  Screenshot(
    'call_transfer',
    (locale) => _call(locale, DemoData.ongoingCall),
    then: _openTransfer,
  ),
  Screenshot(
    'call_transfer_contacts',
    (locale) => _call(locale, DemoData.ongoingCall),
    then: (tester) async {
      // It opens on the tab an earlier screenshot last had open.
      dependencyLocator<StorageRepository>().currentColltactTab =
          ColltactTab.contacts;
      await _openTransfer(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(FontAwesomeIcons.addressBook.data));
    },
  ),
  Screenshot(
    'call_transferring',
    (locale) => DemoApp(
      locale: locale,
      callerState: AttendedTransferStarted(
        origin: CallOrigin.incoming,
        voip: DemoData.transferringCall,
      ),
      home: const CallPage(),
    ),
  ),
  const Screenshot('call_ended', _endedCall),
  const Screenshot('call_feedback', _endedCall, then: _askForFeedback),
  Screenshot(
    'call_feedback_problem',
    _endedCall,
    then: (tester) async {
      await _askForFeedback(tester);
      await _rateBadly(tester);
    },
  ),
  Screenshot(
    'call_feedback_audio_problems',
    _endedCall,
    then: (tester) async {
      await _askForFeedback(tester);
      await _rateBadly(tester);
      await _chooseProblem(tester, CallProblem.audioProblem);
    },
  ),
  Screenshot(
    'call_feedback_thank_you',
    _endedCall,
    then: (tester) async {
      await _askForFeedback(tester);
      await _rateBadly(tester);
      await _chooseProblem(tester, CallProblem.noAudio);
    },
  ),
  Screenshot(
    'contacts',
    (locale) => _colltacts(locale, ColltactTab.contacts),
  ),
  Screenshot(
    'contacts_search',
    (locale) => _colltacts(locale, ColltactTab.contacts),
    then: (tester) => _search(tester, 'an'),
  ),
  Screenshot(
    'contacts_search_no_results',
    (locale) => _colltacts(locale, ColltactTab.contacts),
    then: (tester) => _search(tester, 'Xavier'),
  ),
  Screenshot(
    'contacts_no_permission',
    (locale) => _colltacts(
      locale,
      ColltactTab.contacts,
      contactsPermission: PermissionStatus.permanentlyDenied,
    ),
  ),
  Screenshot(
    'contacts_limited_permission',
    (locale) => _colltacts(
      locale,
      ColltactTab.contacts,
      contactsPermission: PermissionStatus.limited,
    ),
    platform: TargetPlatform.iOS,
  ),
  Screenshot(
    'contact_details',
    (locale) => _colltacts(locale, ColltactTab.contacts),
    then: (tester) =>
        tester.tap(find.text(DemoData.contact('Amara').chosenName!)),
  ),
  Screenshot(
    'colleagues',
    (locale) => _colltacts(locale, ColltactTab.colleagues),
  ),
  Screenshot(
    'colleagues_not_up_to_date',
    (locale) => _colltacts(locale, ColltactTab.colleagues),
    then: (tester) async {
      final resgate = dependencyLocator<Resgate>() as DemoResgate
        ..isConnected = false;
      dependencyLocator<EventBus>().broadcast(
        ColleagueListDidChangeEvent(DemoData.colleagues),
      );
      await tester.pumpAndSettle();
      resgate.isConnected = true;
    },
  ),
  Screenshot(
    'colleague_details',
    (locale) => _colltacts(locale, ColltactTab.colleagues),
    then: (tester) => tester.tap(find.text(DemoData.colleagues.first.name)),
  ),
  Screenshot(
    'shared_contacts',
    (locale) => _colltacts(locale, ColltactTab.sharedContact),
  ),
  Screenshot(
    'shared_contact_details',
    (locale) => _colltacts(locale, ColltactTab.sharedContact),
    then: _openSharedContact,
  ),
  Screenshot(
    'shared_contact_add',
    (locale) => _colltacts(locale, ColltactTab.sharedContact),
    then: (tester) => tester.tap(
      find.descendant(
        of: find.byType(SharedContactItemList),
        matching: find.byType(SettingsButton),
      ),
    ),
  ),
  Screenshot(
    'shared_contact_edit',
    (locale) => _colltacts(locale, ColltactTab.sharedContact),
    then: _editSharedContact,
  ),
  Screenshot(
    'shared_contact_delete',
    (locale) => _colltacts(locale, ColltactTab.sharedContact),
    then: (tester) async {
      await _editSharedContact(tester);
      await _tapVisible(
        tester,
        find.text(
          tester
              .element(find.byType(EditSharedContactPage))
              .msg
              .main
              .contacts
              .sharedContacts
              .form
              .deleteContactButtonTitle,
        ),
      );
    },
  ),
  Screenshot('recents', (locale) => _recents(locale)),
  Screenshot('recents_empty', (locale) => _recents(locale, isEmpty: true)),
  Screenshot(
    'recents_menu',
    (locale) => _recents(locale),
    then: (tester) => tester.tap(find.byType(RecentItemPopupMenu).first),
  ),
  Screenshot(
    'recents_call_details',
    (locale) => _recents(locale),
    then: (tester) async {
      await tester.tap(find.byType(RecentItemPopupMenu).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(FontAwesomeIcons.waveformLines.data));
    },
  ),
  Screenshot(
    'recents_no_microphone_permission',
    (locale) => _recents(
      locale,
      permissions: const {Permission.microphone: PermissionStatus.denied},
    ),
  ),
  Screenshot(
    'recents_no_connection',
    (locale) => _recents(locale, connectivity: ConnectivityType.none),
  ),
  Screenshot(
    'recents_missed',
    (locale) => _recents(locale, onlyMissed: true),
    then: (tester) => tester.tap(find.byType(StylizedSwitch)),
  ),
  Screenshot(
    'recents_company',
    (locale) => _recents(locale, showCompanyCalls: true),
    then: (tester) => tester.tap(
      find
          .descendant(of: find.byType(TabBar), matching: find.byType(Text))
          .last,
    ),
  ),
  Screenshot('settings', (locale) => _settings(locale)),
  Screenshot(
    'settings_do_not_disturb',
    (locale) =>
        _settings(locale, availability: UserAvailabilityStatus.doNotDisturb),
  ),
  Screenshot(
    'settings_available_for_colleagues',
    (locale) => _settings(
      locale,
      availability: UserAvailabilityStatus.availableForColleagues,
    ),
  ),
  Screenshot(
    'settings_device_offline',
    (locale) => _settings(locale),
    then: (tester) => tester
        .element(find.byType(SettingsPage))
        .read<UserAvailabilityStatusCubit>()
        .check(
          availability: DemoData.availability,
          isRingingDeviceOffline: true,
        ),
  ),
  Screenshot(
    'settings_app_preferences',
    (locale) => _settings(locale),
    then: (tester) => _openSettingsSubPage(
      tester,
      FontAwesomeIcons.solidMobileNotch,
    ),
  ),
  Screenshot(
    'settings_user',
    (locale) => _settings(locale),
    then: (tester) => _openSettingsSubPage(tester, FontAwesomeIcons.circleUser),
  ),
  Screenshot(
    'settings_mobile_number',
    (locale) => _settings(locale),
    then: (tester) => _openUserSetting(tester, find.byType(MobileNumberTile)),
  ),
  Screenshot(
    'settings_outgoing_number',
    (locale) => _settings(locale),
    then: (tester) => _openUserSetting(tester, find.byType(OutgoingNumberTile)),
  ),
  Screenshot(
    'settings_change_password',
    (locale) => _settings(locale),
    then: (tester) async {
      await _openSettingsSubPage(tester, FontAwesomeIcons.circleUser);
      await _tapVisible(
        tester,
        find.descendant(
          of: find.byType(ChangePasswordTile),
          matching: find.byType(SettingsButton),
        ),
      );
    },
  ),
  Screenshot(
    'settings_about_the_app',
    (locale) => _settings(locale),
    then: (tester) => _openSettingsSubPage(tester, FontAwesomeIcons.circleInfo),
  ),
  Screenshot(
    'sprint_review_demo',
    (locale) => DemoApp(
      locale: locale,
      home: const _Pushed(SprintReviewDemoPage()),
    ),
  ),
  Screenshot(
    'temporary_redirect',
    (locale) => DemoApp(
      locale: locale,
      temporaryRedirect: DemoData.temporaryRedirect,
      home: const NavigationShell(
        tab: MainPageTab.settings,
        child: _Pushed(ClientSubPage()),
      ),
    ),
  ),
  Screenshot(
    'temporary_redirect_picker',
    (locale) => DemoApp(
      locale: locale,
      temporaryRedirect: DemoData.temporaryRedirect,
      home: const _Pushed(_TemporaryRedirectPicker()),
    ),
  ),
  Screenshot(
    'release_notes',
    (locale) => _recents(locale),
    then: (tester) async => unawaited(
      showDialog<void>(
        context: tester.element(find.byType(RecentCallsPage)),
        builder: (_) => const ReleaseNotesDialog(
          releaseNotes: DemoData.releaseNotes,
          version: '7.0.0',
        ),
      ),
    ),
  ),
  Screenshot(
    'survey_app_rating',
    (locale) => _recents(locale),
    then: (tester) async => unawaited(
      SurveyDialog.show(
        tester.element(find.byType(RecentCallsPage)),
        SurveyId.appRating,
        trigger: const AfterAnAmountOfActionsOnAppLaunchTrigger(),
      ),
    ),
  ),
  Screenshot(
    'survey_contacts',
    (locale) => _recents(locale),
    then: _openContactsSurvey,
  ),
  Screenshot(
    'survey_contacts_question',
    (locale) => _recents(locale),
    then: (tester) async {
      await _openContactsSurvey(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
    },
  ),
  const Screenshot('login', _onboarding),
  Screenshot(
    'password_forgotten',
    _onboarding,
    then: (tester) => tester.tap(
      find.text(
        tester
            .element(find.byType(LoginPage))
            .msg
            .onboarding
            .login
            .button
            .forgotPassword,
      ),
    ),
  ),
  for (final step in [
    OnboardingStep.twoFactorAuthentication,
    OnboardingStep.password,
    OnboardingStep.mobileNumber,
  ])
    _onboardingStep(step),
  // In the order the app asks for them.
  _onboardingStep(
    OnboardingStep.phonePermission,
    platform: TargetPlatform.android,
  ),
  _onboardingStep(OnboardingStep.contactsPermission),
  _onboardingStep(OnboardingStep.microphonePermission),
  _onboardingStep(
    OnboardingStep.bluetoothPermission,
    platform: TargetPlatform.android,
  ),
  _onboardingStep(
    OnboardingStep.ignoreBatteryOptimizationsPermission,
    platform: TargetPlatform.android,
  ),
  _onboardingStep(OnboardingStep.notificationPermission),
  Screenshot(
    'onboarding_welcome',
    _onboarding,
    then: (tester) async {
      // At its own step the welcome page moves on into the app after a moment,
      // so it is shown from the step before it, which has the same background.
      await _onboardingStep(OnboardingStep.notificationPermission).then!(
        tester,
      );
      await tester.pumpAndSettle();
      tester
          // ignore: invalid_use_of_visible_for_testing_member
          .state<OnboardingPageState>(find.byType(OnboardingPage))
          // ignore: invalid_use_of_visible_for_testing_member
          .pageController
          .jumpToPage(
            tester
                .element(find.byType(PageView))
                .read<OnboardingCubit>()
                .state
                .allSteps
                .toList()
                .indexOf(OnboardingStep.welcome),
          );
    },
  ),
];

/// The dialer with a number in it, handed to it as another app does.
DemoApp _dialing(Locale locale) => DemoApp(
  locale: locale,
  arguments: DemoData.dialing,
  home: const _Dialer(),
);

DemoApp _endedCall(Locale locale) => DemoApp(
  locale: locale,
  callerState: FinishedCalling(
    origin: CallOrigin.incoming,
    voip: DemoData.ongoingCall,
  ),
  home: const CallPage(),
);

Future<void> _openTransfer(WidgetTester tester) =>
    tester.tap(find.byIcon(FontAwesomeIcons.arrowRightArrowLeft.data));

/// Asks how the call was, as the call page does for some of the calls.
Future<void> _askForFeedback(WidgetTester tester) async {
  unawaited(
    showDialog<void>(
      context: tester.element(find.byType(CallPage)),
      builder: (_) => CallFeedback(
        onFeedbackReady: (_) {},
        onUserFinishedFeedbackProcess: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _rateBadly(WidgetTester tester) async {
  await tester.tap(find.byIcon(FontAwesomeIcons.solidStar.data).first);
  await tester.pumpAndSettle();
}

Future<void> _chooseProblem(WidgetTester tester, CallProblem problem) async {
  await tester.tap(
    find
        .descendant(
          of: find.byType(SelectCallProblem),
          matching: find.byType(OutlinedButton),
        )
        .at(CallProblem.values.indexOf(problem)),
  );
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String term) async {
  await tester.enterText(find.byType(SearchBar), term);
  FocusManager.instance.primaryFocus?.unfocus();
}

Future<void> _openSharedContact(WidgetTester tester) async {
  await tester.tap(find.textContaining('Pieter Groen'));
  await tester.pumpAndSettle();
}

Future<void> _editSharedContact(WidgetTester tester) async {
  await _openSharedContact(tester);
  await tester.tap(
    find
        .descendant(
          of: find.byType(AppBar),
          // The label on iOS and the pen on Android.
          matching: find.byWidgetPredicate(
            (widget) => widget is Text || widget is FaIcon,
          ),
        )
        .last,
  );
  await tester.pumpAndSettle();
}

Future<void> _openContactsSurvey(WidgetTester tester) async => unawaited(
  ContactsSurveyDialog.show(
    tester.element(find.byType(RecentCallsPage)),
    inviteToCommunity: false,
  ),
);

/// Opens the dialog that changes the setting in [tile], on the user's page.
Future<void> _openUserSetting(WidgetTester tester, Finder tile) async {
  await _openSettingsSubPage(tester, FontAwesomeIcons.circleUser);
  await _tapVisible(
    tester,
    find.descendant(
      of: tile,
      matching: find.byIcon(FontAwesomeIcons.pen.data),
    ),
  );
}

DemoApp _onboarding(Locale locale) =>
    DemoApp(locale: locale, home: OnboardingPage());

/// The onboarding at [step], as the app moves on to it from the login.
Screenshot _onboardingStep(OnboardingStep step, {TargetPlatform? platform}) =>
    Screenshot(
      'onboarding_${step.name.snakeCase}',
      _onboarding,
      platform: platform,
      then: (tester) async {
        final onboarding = tester
            .element(find.byType(PageView))
            .read<OnboardingCubit>();

        // Every permission has been granted, so the steps are only the login
        // and the welcome, and the step comes right after the login.
        if (!onboarding.state.allSteps.contains(step)) {
          onboarding.addStep(step);
        }
        onboarding.forward();
      },
    );

/// Opens the settings sub page listed with [icon], on the settings page as the
/// app pushes it.
Future<void> _openSettingsSubPage(WidgetTester tester, FaIconData icon) async {
  await _tapVisible(
    tester,
    find.byWidgetPredicate(
      (widget) => widget is SubPageLinkTile && widget.icon == icon,
    ),
  );
}

/// Scrolls [finder] into view before tapping it, and lets the page it opens
/// settle.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

DemoApp _settings(
  Locale locale, {
  UserAvailabilityStatus availability = DemoData.availability,
}) => DemoApp(
  locale: locale,
  availability: availability,
  home: NavigationShell(
    tab: MainPageTab.settings,
    child: SettingsPage(navigatorKey: GlobalKey()),
  ),
);

/// With [showCompanyCalls], the recents get an "All" tab with everyone's calls
/// at the company next to the user's own.
DemoApp _recents(
  Locale locale, {
  bool showCompanyCalls = false,
  bool onlyMissed = false,
  bool isEmpty = false,
  Map<Permission, PermissionStatus> permissions = const {},
  ConnectivityType connectivity = ConnectivityType.wifi,
}) {
  DemoRecentCallRepository.onlyMissedFromTheStart = onlyMissed;
  DemoRecentCallRepository.isEmpty = isEmpty;
  unawaited(
    dependencyLocator<SettingsRepository>().change(
      AppSetting.showClientCalls,
      showCompanyCalls,
    ),
  );
  return DemoApp(
    locale: locale,
    permissions: permissions,
    connectivity: connectivity,
    home: const _Recents(),
  );
}

/// An incoming call with [voip] as its state.
DemoApp _call(Locale locale, CallSessionState voip) => DemoApp(
  locale: locale,
  callerState: Calling(origin: CallOrigin.incoming, voip: voip),
  home: const CallPage(),
);

/// The contacts page opens on the tab the user last had open.
DemoApp _colltacts(
  Locale locale,
  ColltactTab tab, {
  PermissionStatus contactsPermission = PermissionStatus.granted,
}) {
  dependencyLocator<StorageRepository>().currentColltactTab = tab;
  return DemoApp(
    locale: locale,
    permissions: {Permission.contacts: contactsPermission},
    home: const _Colltacts(),
  );
}

/// A tab of its own on iOS. On Android the dialer button opens it full screen.
class _Dialer extends StatelessWidget {
  const _Dialer();

  @override
  Widget build(BuildContext context) => context.isIOS
      ? const NavigationShell(
          tab: MainPageTab.dialer,
          child: DialerPage(isInBottomNavBar: true),
        )
      : const DialerPage(isInBottomNavBar: false);
}

class _Colltacts extends StatelessWidget {
  const _Colltacts();

  @override
  Widget build(BuildContext context) => NavigationShell(
    tab: MainPageTab.contacts,
    // As MainPage pads it, to keep the letters clear of the dialer button.
    child: ColltactsPage(bottomLettersPadding: context.isAndroid ? 96 : 0),
  );
}

class _Recents extends StatelessWidget {
  const _Recents();

  @override
  Widget build(BuildContext context) {
    // As MainPage pads it, to keep the list clear of the dialer button.
    final hasDialerButton = context.isAndroid;

    return NavigationShell(
      tab: MainPageTab.recents,
      // As MainPage wraps every tab, for what is wrong with the phone.
      child: ConnectivityAlert(
        child: Notice(
          child: RecentCallsPage(
            listPadding: hasDialerButton
                ? const EdgeInsets.only(bottom: 96)
                : EdgeInsets.zero,
            snackBarPadding: hasDialerButton
                ? const EdgeInsets.only(right: 72)
                : EdgeInsets.zero,
          ),
        ),
      ),
    );
  }
}

/// The app opens the picker once the redirect is known, and the picker only
/// reads its end date when it is first built.
class _TemporaryRedirectPicker extends StatelessWidget {
  const _TemporaryRedirectPicker();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<TemporaryRedirectCubit, TemporaryRedirectState>(
        builder: (context, state) => state is Active
            ? const TemporaryRedirectPickerPage()
            : const SizedBox.shrink(),
      );
}

/// [page] as the app opens it, over another page, so its app bar has a back
/// button.
class _Pushed extends StatelessWidget {
  const _Pushed(this.page);

  final Widget page;

  @override
  Widget build(BuildContext context) => Navigator(
    onGenerateInitialRoutes: (_, _) => [
      MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink()),
      MaterialPageRoute<void>(builder: (_) => page),
    ],
  );
}
