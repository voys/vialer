import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/main_page.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/bottom_navigation_profile_icon.dart';
import 'package:vialer/presentation/shared/widgets/transparent_status_bar.dart';

/// The chrome [MainPage] draws around a tab: the navigation bar and, on
/// Android, the dialer button.
///
/// [MainPage] itself starts the websocket, user refreshes, surveys and update
/// checks, so its chrome is copied here instead. That copy can drift from
/// [MainPage] without anything failing, so keep it to exactly what it draws.
class NavigationShell extends StatelessWidget {
  const NavigationShell({required this.tab, required this.child, super.key});

  final MainPageTab tab;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dialerIsPage = context.isIOS;
    final index = dialerIsPage ? tab.index : tab.index - 1;

    return Scaffold(
      floatingActionButton: !dialerIsPage && tab != MainPageTab.settings
          ? Padding(
              padding: tab == MainPageTab.recents
                  ? const EdgeInsets.only(bottom: 64)
                  : EdgeInsets.zero,
              child: SizedBox(
                height: 62,
                width: 62,
                child: FloatingActionButton(
                  foregroundColor: Colors.white,
                  backgroundColor: context.brand.theme.colors.green1,
                  onPressed: () {},
                  shape: const CircleBorder(),
                  child: const Icon(Icons.dialpad, size: 31),
                ),
              ),
            )
          : null,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: context.brand.theme.colors.grey2),
          ),
        ),
        child: NavigationBar(
          selectedIndex: index,
          destinations: [
            if (dialerIsPage)
              NavigationDestination(
                icon: const Icon(Icons.dialpad),
                label: context.msg.main.dialer.menu.title,
              ),
            NavigationDestination(
              icon: const FaIcon(FontAwesomeIcons.addressBook),
              selectedIcon: const FaIcon(FontAwesomeIcons.solidAddressBook),
              label: context.msg.main.contacts.menu.title,
            ),
            NavigationDestination(
              icon: const FaIcon(FontAwesomeIcons.clockRotateLeft),
              selectedIcon: const FaIcon(
                FontAwesomeIcons.solidClockRotateLeft,
              ),
              label: context.msg.main.recent.menu.title,
            ),
            NavigationDestination(
              icon: const BottomNavigationProfileIcon(active: false),
              selectedIcon: const BottomNavigationProfileIcon(active: true),
              label: context.msg.main.settings.menu.title,
            ),
          ],
        ),
      ),
      body: TransparentStatusBar(child: SafeArea(child: child)),
    );
  }
}
