import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/colltact.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/colltacts/get_contact_sort.dart';
import 'package:vialer/presentation/features/colltacts/controllers/contacts/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../feature_test_utils.dart';

void main() {
  late MockPermissionRepository permissions;
  late MockContactRepository contactRepository;
  late FakeCallerCubit caller;

  final contacts = [TestFactory.contact(), TestFactory.contact()];

  void givenPermission(PermissionStatus status) {
    when(
      permissions.getPermissionStatus(Permission.contacts),
    ).thenAnswer((_) async => status);
  }

  setUp(() async {
    await registerFeatureDependencies();
    permissions =
        dependencyLocator<PermissionRepository>() as MockPermissionRepository;
    contactRepository =
        dependencyLocator<ContactRepository>() as MockContactRepository;
    caller = FakeCallerCubit();
    addTearDown(caller.close);

    when(contactRepository.getContacts()).thenAnswer((_) async => contacts);
    givenPermission(PermissionStatus.granted);
  });

  Future<ContactsCubit> createCubit() async {
    final cubit = ContactsCubit(caller);
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  test('starts out loading', () async {
    final cubit = ContactsCubit(caller);
    addTearDown(cubit.close);

    expect(cubit.state, const ContactsState.loading());
    await pumpEventQueue();
  });

  test('loads the contacts when permission was granted', () async {
    final cubit = await createCubit();

    expect(
      cubit.state,
      ContactsState.loaded(
        contacts: contacts,
        contactSort: defaultContactSort,
        noContactPermission: false,
        dontAskAgain: false,
      ),
    );
    expect(cubit.hasLimitedContactsPermission, isFalse);
  });

  test('loads the contacts with limited permission', () async {
    givenPermission(PermissionStatus.limited);

    final cubit = await createCubit();

    final state = cubit.state as ContactsLoaded;
    expect(state.contacts, contacts);
    expect(state.noContactPermission, isFalse);
    expect(cubit.hasLimitedContactsPermission, isTrue);
  });

  test('has no contacts when permission was denied', () async {
    givenPermission(PermissionStatus.denied);

    final cubit = await createCubit();

    final state = cubit.state as ContactsLoaded;
    expect(state.contacts, isEmpty);
    expect(state.noContactPermission, isTrue);
    // Android lets the app ask again after a plain denial.
    expect(state.dontAskAgain, isFalse);
    verifyNever(contactRepository.getContacts());
  });

  test('does not ask again when permanently denied', () async {
    givenPermission(PermissionStatus.permanentlyDenied);

    final cubit = await createCubit();

    final state = cubit.state as ContactsLoaded;
    expect(state.noContactPermission, isTrue);
    expect(state.dontAskAgain, isTrue);
  });

  test('cleans up the cached contacts when permission was denied', () async {
    givenPermission(PermissionStatus.denied);

    await createCubit();

    verify(contactRepository.cleanUp()).called(greaterThanOrEqualTo(1));
  });

  group('reloadContacts', () {
    test('picks up changed contacts without showing loading', () async {
      final cubit = await createCubit();
      final newContacts = [TestFactory.contact()];
      when(
        contactRepository.getContacts(),
      ).thenAnswer((_) async => newContacts);
      final states = <ContactsState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      await cubit.reloadContacts();
      await pumpEventQueue();

      expect(states, hasLength(1));
      expect((states.single as ContactsLoaded).contacts, newContacts);
    });

    test('drops the contacts when permission was revoked', () async {
      final cubit = await createCubit();
      givenPermission(PermissionStatus.denied);

      await cubit.reloadContacts();

      final state = cubit.state as ContactsLoaded;
      expect(state.contacts, isEmpty);
      expect(state.noContactPermission, isTrue);
    });
  });

  group('requestPermission', () {
    test('loads the contacts once granted', () async {
      givenPermission(PermissionStatus.denied);
      final cubit = await createCubit();
      when(
        permissions.requestPermission(Permission.contacts),
      ).thenAnswer((_) async => PermissionStatus.granted);
      givenPermission(PermissionStatus.granted);

      await cubit.requestPermission();

      final state = cubit.state as ContactsLoaded;
      expect(state.contacts, contacts);
      expect(state.noContactPermission, isFalse);
    });

    test('remembers when the user does not want to be asked again', () async {
      givenPermission(PermissionStatus.denied);
      final cubit = await createCubit();
      when(
        permissions.requestPermission(Permission.contacts),
      ).thenAnswer((_) async => PermissionStatus.permanentlyDenied);

      await cubit.requestPermission();

      final state = cubit.state as ContactsLoaded;
      expect(state.noContactPermission, isTrue);
      expect(state.dontAskAgain, isTrue);
    });
  });

  test('openAppSettings opens the settings app', () async {
    final cubit = await createCubit();

    cubit.openAppSettings();

    verify(permissions.openAppSettings()).called(1);
  });

  test(
    'requestMoreRestrictedContacts opens the settings app and tracks it',
    () async {
      when(permissions.openAppSettings()).thenAnswer((_) async => true);
      final cubit = await createCubit();

      cubit.requestMoreRestrictedContacts();
      await pumpEventQueue();

      verify(permissions.openAppSettings()).called(1);
      verify(
        (dependencyLocator<MetricsRepository>() as MockMetricsRepository).track(
          'contacts-permission-more-contacts-requested',
        ),
      ).called(1);
    },
  );

  test('call places the call with contacts as the origin', () async {
    final cubit = await createCubit();

    await cubit.call(TestFactory.mobileNumber);

    expect(caller.calls, [(TestFactory.mobileNumber, CallOrigin.contacts)]);
  });

  group('refreshColltactContact', () {
    test('returns the latest version of the contact', () async {
      final latest = TestFactory.contact(identifier: 'contact-1');
      when(
        contactRepository.getContacts(),
      ).thenAnswer((_) async => [TestFactory.contact(), latest]);
      final cubit = await createCubit();
      final old = TestFactory.contact(identifier: 'contact-1');

      expect(
        cubit.refreshColltactContact(Colltact.contact(old)),
        Colltact.contact(latest),
      );
    });

    test('returns the contact as is when it no longer exists', () async {
      final cubit = await createCubit();
      final colltact = Colltact.contact(TestFactory.contact());

      expect(cubit.refreshColltactContact(colltact), colltact);
    });

    test('returns other kinds of colltacts as is', () async {
      final cubit = await createCubit();
      final colltact = Colltact.sharedContact(TestFactory.sharedContact());

      expect(cubit.refreshColltactContact(colltact), colltact);
    });
  });
}
