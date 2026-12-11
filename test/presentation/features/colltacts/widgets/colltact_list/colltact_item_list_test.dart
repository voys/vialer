import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/colltact_item_list.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/group_header.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/restricted_permission_warning.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/util/kind.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/widget.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../feature_test_utils.dart';

/// Loading indicators animate forever, so pumpAndSettle can't be used.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  late ColltactCubits cubits;

  setUp(() async => registerFeatureDependencies());

  Future<void> pumpList(
    WidgetTester tester,
    ColltactKind kind, {
    List<Contact> contacts = const [],
    List<SharedContact> sharedContacts = const [],
    List<Colleague>? colleagues,
    PermissionStatus contactsPermission = PermissionStatus.granted,
    String searchTerm = '',
  }) async {
    cubits = ColltactCubits(
      contacts: contacts,
      sharedContacts: sharedContacts,
      contactsPermission: contactsPermission,
    );
    addTearDown(cubits.close);
    if (colleagues != null) cubits.loadColleagues(colleagues);

    await tester.pumpLocalizedWidget(
      cubits.provide(
        ColltactTabsInheritedWidget(
          searchTerm: searchTerm,
          bottomLettersPadding: 0,
          child: ColltactItemList(kind),
        ),
      ),
    );
    await settle(tester);
  }

  List<String> headers(WidgetTester tester) => tester
      .widgetList<GroupHeader>(find.byType(GroupHeader))
      .map((header) => header.group)
      .toList();

  /// The names in the order they are shown.
  List<String> names(WidgetTester tester, Iterable<String> expected) {
    final found = expected.where(
      (name) => find.text(name).evaluate().isNotEmpty,
    );
    return found.toList()..sort(
      (a, b) => tester
          .getTopLeft(find.text(a).first)
          .dy
          .compareTo(tester.getTopLeft(find.text(b).first).dy),
    );
  }

  group('contacts', () {
    testWidgets('groups contacts by the first letter of their name', (
      tester,
    ) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        contacts: [
          TestFactory.contact(givenName: 'Bob', familyName: 'Smit'),
          TestFactory.contact(givenName: 'anna', familyName: 'Smit'),
          TestFactory.contact(givenName: 'Bea', familyName: 'Smit'),
        ],
      );

      expect(headers(tester), ['A', 'B']);
      expect(
        names(tester, ['anna Smit', 'Bea Smit', 'Bob Smit']),
        ['anna Smit', 'Bea Smit', 'Bob Smit'],
      );
    });

    testWidgets('groups letters with diacritics with the plain letter', (
      tester,
    ) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        contacts: [
          TestFactory.contact(givenName: 'Émile', familyName: 'Zola'),
          TestFactory.contact(givenName: 'Eva', familyName: 'Smit'),
        ],
      );

      expect(headers(tester), ['E']);
    });

    testWidgets('places contacts without a letter at the bottom', (
      tester,
    ) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        contacts: [
          TestFactory.contact(givenName: '1st', familyName: 'Contact'),
          TestFactory.contact(givenName: 'Zara', familyName: 'Smit'),
        ],
      );

      expect(headers(tester), ['Z', '#']);
    });

    testWidgets('groups non-latin letters as letters', (tester) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        contacts: [
          TestFactory.contact(givenName: 'Ωmega', familyName: 'Smit'),
        ],
      );

      expect(headers(tester), ['Ω']);
    });

    testWidgets('only shows contacts matching the search term', (
      tester,
    ) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        searchTerm: 'BEA',
        contacts: [
          TestFactory.contact(givenName: 'Bob', familyName: 'Smit'),
          TestFactory.contact(givenName: 'Bea', familyName: 'Smit'),
        ],
      );

      expect(find.text('Bea Smit'), findsOneWidget);
      expect(find.text('Bob Smit'), findsNothing);
    });

    testWidgets('shows a loading indicator while loading', (tester) async {
      cubits = ColltactCubits(loadContacts: false);
      addTearDown(cubits.close);

      await tester.pumpLocalizedWidget(
        cubits.provide(
          const ColltactTabsInheritedWidget(
            searchTerm: '',
            bottomLettersPadding: 0,
            child: ColltactItemList(ColltactKind.contact),
          ),
        ),
      );

      await settle(tester);

      expect(find.text('Loading your contacts...'), findsOneWidget);
    });

    testWidgets('explains that there are no contacts', (tester) async {
      await pumpList(tester, ColltactKind.contact);

      expect(find.text('No contacts found'), findsOneWidget);
    });

    testWidgets('asks for permission when it was denied', (tester) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        contactsPermission: PermissionStatus.denied,
      );

      expect(
        find.text('Vialer needs permission to display your contacts.'),
        findsOneWidget,
      );
      expect(find.text('Give permission'), findsOneWidget);
    });

    testWidgets('sends the user to the settings when permanently denied', (
      tester,
    ) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        contactsPermission: PermissionStatus.permanentlyDenied,
      );

      expect(find.text('Open settings'), findsOneWidget);
    });

    testWidgets('warns about missing contacts with limited permission', (
      tester,
    ) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        contactsPermission: PermissionStatus.limited,
        contacts: [TestFactory.contact()],
      );

      expect(find.byType(RestrictedPermissionWarning), findsOneWidget);
    });

    testWidgets('does not warn with full permission', (tester) async {
      await pumpList(
        tester,
        ColltactKind.contact,
        contacts: [TestFactory.contact()],
      );

      expect(find.byType(RestrictedPermissionWarning), findsNothing);
    });

    group('without search results', () {
      testWidgets('says nothing was found', (tester) async {
        await pumpList(
          tester,
          ColltactKind.contact,
          searchTerm: 'xyz',
          contacts: [TestFactory.contact()],
        );

        expect(find.text('No matches found'), findsOneWidget);
        expect(find.text('No contacts were found for "xyz".'), findsOneWidget);
        expect(find.textContaining('Call '), findsNothing);
      });

      testWidgets('offers to call a searched number', (tester) async {
        await pumpList(
          tester,
          ColltactKind.contact,
          searchTerm: '0612345678',
          contacts: [TestFactory.contact()],
        );

        await tester.tap(find.text('Call 0612345678'));

        expect(cubits.caller.calls, [('0612345678', CallOrigin.contacts)]);
      });

      testWidgets('does not offer to call a number longer than 13 digits', (
        tester,
      ) async {
        await pumpList(
          tester,
          ColltactKind.contact,
          searchTerm: '06123456789012',
          contacts: [TestFactory.contact()],
        );

        expect(find.textContaining('Call '), findsNothing);
      });
    });
  });

  group('shared contacts', () {
    testWidgets('lists shared contacts by display name', (tester) async {
      await pumpList(
        tester,
        ColltactKind.sharedContact,
        sharedContacts: [
          TestFactory.sharedContact(
            givenName: 'Piet',
            familyName: 'Jansen',
            companyName: 'Bakkerij',
          ),
          TestFactory.sharedContact(
            companyName: 'Apotheek',
          ).copyWith(givenName: null, familyName: null),
        ],
      );

      expect(headers(tester), ['A', 'P']);
      expect(find.text('Piet Jansen (Bakkerij)'), findsOneWidget);
      expect(find.text('Apotheek'), findsOneWidget);
    });

    testWidgets('explains that there are no shared contacts', (tester) async {
      await pumpList(tester, ColltactKind.sharedContact);

      expect(find.text('No shared contacts found'), findsOneWidget);
      expect(
        find.textContaining(RegExp('add shared contact', caseSensitive: false)),
        findsOneWidget,
      );
    });
  });

  group('colleagues', () {
    final online = TestFactory.colleague(
      name: 'Online Olga',
    );
    final offline = TestFactory.colleague(
      name: 'Offline Otto',
      status: ColleagueAvailabilityStatus.offline,
    );

    testWidgets('shows a loading indicator until colleagues arrive', (
      tester,
    ) async {
      await pumpList(tester, ColltactKind.colleague);

      expect(find.text('Loading your colleagues...'), findsOneWidget);
    });

    testWidgets('only shows online colleagues by default', (tester) async {
      await pumpList(
        tester,
        ColltactKind.colleague,
        colleagues: [online, offline],
      );

      expect(find.text('Online Olga'), findsOneWidget);
      expect(find.text('Offline Otto'), findsNothing);
    });

    testWidgets('shows all colleagues when not filtering', (tester) async {
      await pumpList(
        tester,
        ColltactKind.colleague,
        colleagues: [online, offline],
      );

      cubits.colleagues.showOnlineColleaguesOnly = false;
      await settle(tester);

      expect(find.text('Online Olga'), findsOneWidget);
      expect(find.text('Offline Otto'), findsOneWidget);
    });

    testWidgets('explains that no colleagues are online', (tester) async {
      await pumpList(tester, ColltactKind.colleague, colleagues: [offline]);

      expect(find.text('No colleagues online'), findsOneWidget);
    });

    testWidgets('says no colleague matches the search term', (tester) async {
      await pumpList(
        tester,
        ColltactKind.colleague,
        colleagues: [online],
        searchTerm: 'xyz',
      );

      expect(
        find.text('There were no colleagues found for "xyz".'),
        findsOneWidget,
      );
    });

    testWidgets('calls a searched number with colleagues as the origin', (
      tester,
    ) async {
      await pumpList(
        tester,
        ColltactKind.colleague,
        colleagues: [online],
        searchTerm: '201',
      );

      await tester.tap(find.text('Call 201'));

      expect(cubits.caller.calls, [('201', CallOrigin.colleagues)]);
    });
  });

  testWidgets('shows the side letters with eight or more groups', (
    tester,
  ) async {
    await pumpList(
      tester,
      ColltactKind.contact,
      contacts: [
        for (final letter in 'ABCDEFGH'.split(''))
          TestFactory.contact(givenName: '${letter}name', familyName: 'Smit'),
      ],
    );

    // Each letter shows once as a group header and once on the side.
    expect(find.text('A'), findsNWidgets(2));
  });

  testWidgets('hides the side letters with fewer than eight groups', (
    tester,
  ) async {
    await pumpList(
      tester,
      ColltactKind.contact,
      contacts: [
        for (final letter in 'ABCDEFG'.split(''))
          TestFactory.contact(givenName: '${letter}name', familyName: 'Smit'),
      ],
    );

    expect(find.text('A'), findsOneWidget);
  });
}
