import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/get_shared_contacts.dart';
import 'package:vialer/presentation/features/dialer/widgets/t9/widget.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../../onboarding/helpers.dart';

void main() {
  late MockMetricsRepository metrics;
  late TextEditingController controller;
  late List<Contact> contacts;

  setUp(() async {
    final storage = await registerOnboardingDependencies();
    storage.user = TestFactory.user();
    metrics = dependencyLocator<MetricsRepository>() as MockMetricsRepository;
    final permissions =
        dependencyLocator<PermissionRepository>() as MockPermissionRepository;
    final contactRepository =
        dependencyLocator<ContactRepository>() as MockContactRepository;
    final colleagues =
        dependencyLocator<ColleaguesRepository>() as MockColleaguesRepository;
    final getSharedContacts = MockGetSharedContactsUseCase();
    registerMock<GetSharedContactsUseCase>(getSharedContacts);

    contacts = [
      TestFactory.contact(
        chosenName: 'Jan Jansen',
        phoneNumbers: [TestFactory.item(value: TestFactory.mobileNumber)],
      ),
      TestFactory.contact(
        chosenName: 'Piet de Vries',
        phoneNumbers: [TestFactory.item(value: '+31201234567')],
      ),
    ];
    when(
      permissions.getPermissionStatus(Permission.contacts),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      contactRepository.getContacts(latest: anyNamed('latest')),
    ).thenAnswer((_) async => contacts);
    when(colleagues.getColleaguesFromCache()).thenReturn([]);
    when(
      getSharedContacts(
        forceSharedContactsRefresh: anyNamed('forceSharedContactsRefresh'),
      ),
    ).thenAnswer((_) async => []);

    controller = TextEditingController();
    addTearDown(controller.dispose);
  });

  /// Searching runs in an isolate, so real time has to pass.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  Future<void> pumpList(WidgetTester tester) async {
    await tester.pumpLocalizedWidget(
      Column(children: [T9ColltactsListView(controller: controller)]),
    );
    await settle(tester);
  }

  Future<void> type(WidgetTester tester, String input) async {
    controller.text = input;
    await settle(tester);
  }

  testWidgets('shows nothing without input', (tester) async {
    await pumpList(tester);

    expect(find.text('Jan Jansen'), findsNothing);
    expect(find.text('Piet de Vries'), findsNothing);
  });

  testWidgets('shows the colltacts matching the input', (tester) async {
    await pumpList(tester);

    await type(tester, '526');

    expect(find.text('Jan Jansen'), findsOneWidget);
    expect(find.text(TestFactory.mobileNumber), findsOneWidget);
    expect(find.text('Piet de Vries'), findsNothing);
  });

  testWidgets('follows the input as it changes', (tester) async {
    await pumpList(tester);

    await type(tester, '526');
    await type(tester, '7438');

    expect(find.text('Jan Jansen'), findsNothing);
    expect(find.text('Piet de Vries'), findsOneWidget);
  });

  testWidgets('fills in the number of a chosen colltact', (tester) async {
    await pumpList(tester);
    await type(tester, '7438');

    await tester.tap(find.text('Piet de Vries'));
    await settle(tester);

    expect(controller.text, '+31201234567');
    verify(
      metrics.track('contact-t9-selected', {'type': 'contact'}),
    ).called(1);
  });

  testWidgets('stops following the input once removed', (tester) async {
    await pumpList(tester);
    await tester.pumpLocalizedWidget(const SizedBox());

    controller.text = '526';
    await settle(tester);

    expect(tester.takeException(), isNull);
  });
}
