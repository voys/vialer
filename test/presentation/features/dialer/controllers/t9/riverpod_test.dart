import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/colltact.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/events/colleague_list_did_change.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/get_shared_contacts.dart';
import 'package:vialer/presentation/features/dialer/controllers/t9/riverpod.dart';
import 'package:vialer/presentation/features/dialer/controllers/t9/state.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockPermissionRepository permissions;
  late MockContactRepository contactRepository;
  late MockColleaguesRepository colleaguesRepository;
  late MockGetSharedContactsUseCase getSharedContacts;
  late EventBus eventBus;
  late ProviderContainer container;

  late List<Contact> contacts;
  late List<Colleague> colleagues;
  late List<SharedContact> sharedContacts;

  setUp(() async {
    await registerInMemoryStorage(user: TestFactory.user());
    eventBus = registerEventBus();
    permissions = MockPermissionRepository();
    contactRepository = MockContactRepository();
    colleaguesRepository = MockColleaguesRepository();
    getSharedContacts = MockGetSharedContactsUseCase();
    registerMock<PermissionRepository>(permissions);
    registerMock<ContactRepository>(contactRepository);
    registerMock<ColleaguesRepository>(colleaguesRepository);
    registerMock<GetSharedContactsUseCase>(getSharedContacts);

    contacts = [];
    colleagues = [];
    sharedContacts = [];
    when(
      permissions.getPermissionStatus(Permission.contacts),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      contactRepository.getContacts(latest: anyNamed('latest')),
    ).thenAnswer((_) async => contacts);
    when(
      colleaguesRepository.getColleaguesFromCache(),
    ).thenAnswer((_) => colleagues);
    when(
      getSharedContacts(
        forceSharedContactsRefresh: anyNamed('forceSharedContactsRefresh'),
      ),
    ).thenAnswer((_) async => sharedContacts);

    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  T9Colltacts notifier() => container.read(t9ColltactsProvider.notifier);

  T9ColltactsState state() => container.read(t9ColltactsProvider);

  /// Searching happens in an isolate, so wait for real.
  Future<T9ColltactsState> stateWhere(
    bool Function(T9ColltactsState state) matches,
  ) {
    final completer = Completer<T9ColltactsState>();
    final subscription = container.listen(t9ColltactsProvider, (_, state) {
      if (matches(state) && !completer.isCompleted) completer.complete(state);
    }, fireImmediately: true);
    return completer.future
        .timeout(const Duration(seconds: 5))
        .whenComplete(subscription.close);
  }

  Future<ColltactsLoaded> load() async {
    await notifier().loadColltactsIfAllowed();
    return await stateWhere((state) => state is ColltactsLoaded)
        as ColltactsLoaded;
  }

  Future<List<String>> search(String input) async {
    await notifier().filter(input);
    return (state() as ColltactsLoaded).filteredColltacts
        .map((t9) => '${t9.colltact.name} ${t9.relevantPhoneNumber.value}')
        .toList();
  }

  Contact contact(String name, List<String> numbers) => TestFactory.contact(
    chosenName: name,
    phoneNumbers: [
      for (final number in numbers) TestFactory.item(value: number),
    ],
  );

  test('starts out loading', () {
    expect(state(), const T9ColltactsState.loading());
  });

  group('loadColltactsIfAllowed', () {
    test('loads contacts, colleagues and shared contacts', () async {
      final janContact = contact('Jan Jansen', [TestFactory.mobileNumber]);
      final colleague = TestFactory.colleague(name: 'Piet');
      final sharedContact = TestFactory.sharedContact(givenName: 'Klaas');
      contacts = [janContact];
      colleagues = [colleague];
      sharedContacts = [sharedContact];

      final loaded = await load();

      expect(loaded.colltacts, [
        Colltact.contact(janContact),
        Colltact.colleague(colleague),
        Colltact.sharedContact(sharedContact),
      ]);
      expect(loaded.filteredColltacts, isEmpty);
    });

    test('asks again when permission was denied', () async {
      when(
        permissions.getPermissionStatus(Permission.contacts),
      ).thenAnswer((_) async => PermissionStatus.denied);

      await notifier().loadColltactsIfAllowed();

      expect(state(), const T9ColltactsState.noPermission(dontAskAgain: false));
      verifyNever(contactRepository.getContacts(latest: anyNamed('latest')));
    });

    test('does not ask again when permanently denied', () async {
      when(
        permissions.getPermissionStatus(Permission.contacts),
      ).thenAnswer((_) async => PermissionStatus.permanentlyDenied);

      await notifier().loadColltactsIfAllowed();

      expect(state(), const T9ColltactsState.noPermission(dontAskAgain: true));
    });

    test('loads with limited access to contacts', () async {
      when(
        permissions.getPermissionStatus(Permission.contacts),
      ).thenAnswer((_) async => PermissionStatus.limited);

      expect(await load(), isA<ColltactsLoaded>());
    });
  });

  group('filter', () {
    setUp(() {
      contacts = [
        contact('Jan Jansen', ['+31 6 12345678']),
        contact('Piet de Vries', ['+31201234567', '+31687654321']),
        contact('Éva Müller', ['+4930123456']),
      ];
      colleagues = [TestFactory.colleague(name: 'Kees Bakker')];
      sharedContacts = [
        TestFactory.sharedContact(
          givenName: 'Anna',
          familyName: 'Smit',
          phoneNumbers: [
            TestFactory.sharedContactPhoneNumber(
              phoneNumberFlat: '+3250123456',
            ),
          ],
        ),
      ];
    });

    test('matches the start of a first name', () async {
      await load();

      expect(await search('526'), ['Jan Jansen +31 6 12345678']);
    });

    test('matches first and last name typed together', () async {
      await load();

      expect(await search('526526736'), ['Jan Jansen +31 6 12345678']);
    });

    test('matches every number of a contact separately', () async {
      await load();

      expect(await search('7438'), [
        'Piet de Vries +31201234567',
        'Piet de Vries +31687654321',
      ]);
    });

    test('matches names ignoring diacritics', () async {
      await load();

      expect(await search('382'), ['Éva Müller +4930123456']);
    });

    test('matches colleagues by name', () async {
      await load();

      expect(await search('5337'), [
        isA<String>().having((s) => s, 'name', startsWith('Kees Bakker')),
      ]);
    });

    test('matches shared contacts by their flat number', () async {
      await load();

      expect(await search('3250'), ['Anna Smit +3250123456']);
    });

    test('matches digits anywhere in a number, ignoring spaces', () async {
      await load();

      expect(await search('612345'), ['Jan Jansen +31 6 12345678']);
    });

    test('ignores a leading zero to match international numbers', () async {
      await load();

      expect(await search('0687654321'), ['Piet de Vries +31687654321']);
    });

    test('only matches numbers for digits without letters', () async {
      await load();

      expect(await search('1'), [
        'Jan Jansen +31 6 12345678',
        'Piet de Vries +31201234567',
        'Piet de Vries +31687654321',
        'Éva Müller +4930123456',
        'Anna Smit +3250123456',
      ]);
    });

    test('clears the results for empty input', () async {
      await load();
      await search('526');

      expect(await search(''), isEmpty);
    });

    test('does nothing before the colltacts are loaded', () async {
      await notifier().filter('526');

      expect(state(), const T9ColltactsState.loading());
    });

    test('does nothing without permission', () async {
      when(
        permissions.getPermissionStatus(Permission.contacts),
      ).thenAnswer((_) async => PermissionStatus.denied);
      await notifier().loadColltactsIfAllowed();

      await notifier().filter('526');

      expect(state(), isA<NoPermission>());
    });

    test('shows the results of the latest input', () async {
      await load();

      final first = notifier().filter('5');
      final second = notifier().filter('526');
      await Future.wait([first, second]);

      expect(
        (state() as ColltactsLoaded).filteredColltacts.map(
          (t9) => t9.colltact.name,
        ),
        ['Jan Jansen'],
      );
    });
  });

  group('when colleagues change', () {
    test('reloads when a colleague was added', () async {
      await load();
      final newColleague = TestFactory.colleague(name: 'Kees');
      colleagues = [newColleague];

      eventBus.broadcast(ColleagueListDidChangeEvent(colleagues));
      final loaded = await stateWhere(
        (state) =>
            state is ColltactsLoaded &&
            state.colltacts.contains(Colltact.colleague(newColleague)),
      );

      expect(loaded, isA<ColltactsLoaded>());
    });

    test('does not reload when only the availability changed', () async {
      final colleague = TestFactory.colleague(name: 'Kees');
      colleagues = [colleague];
      await load();

      eventBus.broadcast(
        ColleagueListDidChangeEvent([
          colleague.copyWith(status: ColleagueAvailabilityStatus.busy),
        ]),
      );
      await pumpEventQueue();

      verify(colleaguesRepository.getColleaguesFromCache()).called(1);
    });

    test('does not load before the colltacts were loaded', () async {
      eventBus.broadcast(
        ColleagueListDidChangeEvent([TestFactory.colleague()]),
      );
      await pumpEventQueue();

      verifyNever(colleaguesRepository.getColleaguesFromCache());
      expect(state(), const T9ColltactsState.loading());
    });
  });
}
