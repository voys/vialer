import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/colltacts/colltact_tab.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/colltacts/controllers/cubit.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/widget.dart';

import '../../../../../mocks.dart';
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

  Future<void> pumpList(
    WidgetTester tester, {
    Permissions permissions = const {},
    List<Contact> contacts = const [],
    List<Colleague>? colleagues,
    double bottomLettersPadding = 0,
    bool websocketConnected = true,
  }) async {
    await registerFeatureDependencies(
      user: TestFactory.user(permissions: permissions),
    );
    when(
      (dependencyLocator<Resgate>() as MockResgate).isConnected,
    ).thenReturn(websocketConnected);
    cubits = ColltactCubits(contacts: contacts);
    final tabs = ColltactsTabsCubit(
      cubits.contacts,
      cubits.colleagues,
      cubits.sharedContacts,
    );
    addTearDown(() async {
      await tabs.close();
      await cubits.close();
    });
    if (colleagues != null) cubits.loadColleagues(colleagues);

    await tester.pumpLocalizedWidget(
      BlocProvider.value(
        value: tabs,
        child: cubits.provide(
          ColltactList(
            bottomLettersPadding: bottomLettersPadding,
            detailsBuilder: (_, colltact) =>
                Text('Details of ${colltact.name}'),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('shows the contacts and shared contacts tabs', (tester) async {
    await pumpList(tester);

    expect(find.text('CONTACTS'), findsOneWidget);
    expect(find.text('SHARED'), findsOneWidget);
    expect(find.text('COLLEAGUES'), findsNothing);
  });

  testWidgets('shows the colleagues tab with permission', (tester) async {
    await pumpList(tester, permissions: {Permission.canViewColleagues});

    expect(find.text('COLLEAGUES'), findsOneWidget);
  });

  testWidgets('filters the list on the search term', (tester) async {
    await pumpList(
      tester,
      contacts: [
        TestFactory.contact(givenName: 'Bob', familyName: 'Smit'),
        TestFactory.contact(givenName: 'Bea', familyName: 'Smit'),
      ],
    );

    await tester.enterText(find.byType(TextField), 'bea');
    await settle(tester);

    expect(find.text('Bea Smit', findRichText: true), findsOneWidget);
    expect(find.text('Bob Smit', findRichText: true), findsNothing);
  });

  testWidgets('opens the details of a tapped contact', (tester) async {
    await pumpList(
      tester,
      contacts: [TestFactory.contact(givenName: 'Bea', familyName: 'Smit')],
    );

    await tester.tap(find.text('Bea Smit'));
    await settle(tester);

    expect(find.text('Details of Bea Smit'), findsOneWidget);
  });

  testWidgets('remembers the selected tab', (tester) async {
    await pumpList(tester);

    await tester.tap(find.text('SHARED'));
    await settle(tester);

    expect(
      dependencyLocator<StorageRepository>().currentColltactTab,
      ColltactTab.sharedContact,
    );
  });

  testWidgets('warns when colleague statuses are not up to date', (
    tester,
  ) async {
    await pumpList(
      tester,
      websocketConnected: false,
      permissions: {Permission.canViewColleagues},
      colleagues: [TestFactory.colleague()],
    );

    expect(find.text('Cannot retrieve statuses'), findsOneWidget);
  });
}
