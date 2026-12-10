import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart' show CallSessionState;
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/colltacts/colltact_tab.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/business_availability/controllers/temporary_redirect/cubit.dart';
import 'package:vialer/presentation/features/business_availability/pages/temporary_redirect/page.dart';
import 'package:vialer/presentation/features/call/call_page.dart';
import 'package:vialer/presentation/features/colltacts/pages/colltacts_page.dart';
import 'package:vialer/presentation/features/dialer/dialer_page.dart';
import 'package:vialer/presentation/features/main_page.dart';
import 'package:vialer/presentation/features/recent/recent_calls_page.dart';
import 'package:vialer/presentation/features/settings/pages/client.dart';
import 'package:vialer/presentation/features/settings/pages/settings.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/widgets/stylized_switch.dart';

import 'demo_data.dart';
import 'src/demo_app.dart';
import 'src/fakes.dart';
import 'src/navigation_shell.dart';

/// One image in every set, named after its file.
class Screenshot {
  const Screenshot(this.name, this.build, {this.then});

  final String name;
  final Widget Function(Locale locale) build;

  /// What to tap or type once the screen has settled, for what is only
  /// reached that way, such as a dialog.
  final Future<void> Function(WidgetTester tester)? then;
}

/// In the order the stores show them.
final screenshots = [
  Screenshot(
    'dialer',
    (locale) => DemoApp(
      locale: locale,
      // How another app hands the dialer a number.
      arguments: DemoData.dialing,
      home: const _Dialer(),
    ),
  ),
  Screenshot(
    'dialer_empty',
    (locale) => DemoApp(locale: locale, home: const _Dialer()),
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
    'call_keypad',
    (locale) => _call(locale, DemoData.ongoingCall),
    then: (tester) => tester.tap(find.byIcon(Icons.dialpad)),
  ),
  Screenshot(
    'contacts',
    (locale) => _colltacts(locale, ColltactTab.contacts),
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
    'colleague_details',
    (locale) => _colltacts(locale, ColltactTab.colleagues),
    then: (tester) => tester.tap(find.text(DemoData.colleagues.first.name)),
  ),
  Screenshot(
    'shared_contacts',
    (locale) => _colltacts(locale, ColltactTab.sharedContact),
  ),
  Screenshot('recents', (locale) => _recents(locale)),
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
];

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
}) {
  DemoRecentCallRepository.onlyMissedFromTheStart = onlyMissed;
  unawaited(
    dependencyLocator<SettingsRepository>().change(
      AppSetting.showClientCalls,
      showCompanyCalls,
    ),
  );
  return DemoApp(locale: locale, home: const _Recents());
}

/// An incoming call with [voip] as its state.
DemoApp _call(Locale locale, CallSessionState voip) => DemoApp(
  locale: locale,
  callerState: Calling(origin: CallOrigin.incoming, voip: voip),
  home: const CallPage(),
);

/// The contacts page opens on the tab the user last had open.
DemoApp _colltacts(Locale locale, ColltactTab tab) {
  dependencyLocator<StorageRepository>().currentColltactTab = tab;
  return DemoApp(locale: locale, home: const _Colltacts());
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
      child: RecentCallsPage(
        listPadding: hasDialerButton
            ? const EdgeInsets.only(bottom: 96)
            : EdgeInsets.zero,
        snackBarPadding: hasDialerButton
            ? const EdgeInsets.only(right: 72)
            : EdgeInsets.zero,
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
