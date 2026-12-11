import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/authentication/user_logged_in.dart';
import 'package:vialer/data/models/colltacts/colltact.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/authentication/user_was_logged_out.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/get_shared_contacts.dart';
import 'package:vialer/presentation/features/colltacts/controllers/shared_contacts/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../feature_test_utils.dart';

void main() {
  late EventBus eventBus;
  late MockGetSharedContactsUseCase getSharedContacts;
  late FakeCallerCubit caller;
  late List<SharedContact> sharedContacts;

  setUp(() async {
    eventBus = await registerFeatureDependencies();
    getSharedContacts =
        dependencyLocator<GetSharedContactsUseCase>()
            as MockGetSharedContactsUseCase;
    caller = FakeCallerCubit();
    addTearDown(caller.close);

    sharedContacts = [TestFactory.sharedContact()];
    when(
      getSharedContacts(
        forceSharedContactsRefresh: anyNamed('forceSharedContactsRefresh'),
      ),
    ).thenAnswer((_) async => sharedContacts);
  });

  Future<SharedContactsCubit> createCubit() async {
    final cubit = SharedContactsCubit(caller);
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  test('starts out loading', () async {
    final cubit = SharedContactsCubit(caller);
    addTearDown(cubit.close);

    expect(cubit.state, const SharedContactsState.loading());
    await pumpEventQueue();
  });

  test('loads the cached shared contacts', () async {
    final cubit = await createCubit();

    expect(
      cubit.state,
      SharedContactsState.loaded(sharedContacts: sharedContacts),
    );
    verify(getSharedContacts()).called(1);
  });

  group('loadSharedContacts', () {
    test('fetches from the server on a full refresh', () async {
      final cubit = await createCubit();

      await cubit.loadSharedContacts(fullRefresh: true);

      verify(getSharedContacts(forceSharedContactsRefresh: true)).called(1);
    });

    test('keeps showing the contacts while reloading', () async {
      final cubit = await createCubit();
      final reloaded = Completer<List<SharedContact>>();
      when(
        getSharedContacts(forceSharedContactsRefresh: true),
      ).thenAnswer((_) => reloaded.future);

      final loading = cubit.loadSharedContacts(fullRefresh: true);
      await pumpEventQueue();

      expect(cubit.state, isA<SharedContactsLoaded>());
      final latest = [TestFactory.sharedContact()];
      reloaded.complete(latest);
      await loading;
      expect(
        cubit.state,
        SharedContactsState.loaded(sharedContacts: latest),
      );
    });
  });

  test('goes back to loading when the user logs out', () async {
    final cubit = await createCubit();

    eventBus.broadcast(const UserWasLoggedOutEvent());
    await pumpEventQueue();

    expect(cubit.state, const SharedContactsState.loading());
  });

  test('loads the shared contacts of a user that logged in', () async {
    final cubit = await createCubit();
    eventBus.broadcast(const UserWasLoggedOutEvent());
    await pumpEventQueue();
    sharedContacts = [TestFactory.sharedContact()];

    eventBus.broadcast(UserLoggedIn(user: TestFactory.user()));
    await pumpEventQueue();

    expect(
      cubit.state,
      SharedContactsState.loaded(sharedContacts: sharedContacts),
    );
  });

  test('call places the call with shared contacts as the origin', () async {
    final cubit = await createCubit();

    await cubit.call(TestFactory.mobileNumber);

    expect(
      caller.calls,
      [(TestFactory.mobileNumber, CallOrigin.sharedContacts)],
    );
  });

  group('refreshColltactSharedContact', () {
    test('returns the latest version of the shared contact', () async {
      final latest = TestFactory.sharedContact(id: 'shared-1');
      sharedContacts = [TestFactory.sharedContact(), latest];
      final cubit = await createCubit();
      final old = TestFactory.sharedContact(id: 'shared-1');

      expect(
        cubit.refreshColltactSharedContact(Colltact.sharedContact(old)),
        Colltact.sharedContact(latest),
      );
    });

    test('returns the shared contact as is when it no longer exists', () async {
      final cubit = await createCubit();
      final colltact = Colltact.sharedContact(TestFactory.sharedContact());

      expect(cubit.refreshColltactSharedContact(colltact), colltact);
    });

    test('returns other kinds of colltacts as is', () async {
      final cubit = await createCubit();
      final colltact = Colltact.contact(TestFactory.contact());

      expect(cubit.refreshColltactSharedContact(colltact), colltact);
    });
  });

  group('isLoadedWithNoEmptyList', () {
    test('is false while loading', () {
      expect(
        const SharedContactsState.loading().isLoadedWithNoEmptyList,
        isFalse,
      );
    });

    test('is false without shared contacts', () {
      expect(
        const SharedContactsState.loaded(
          sharedContacts: [],
        ).isLoadedWithNoEmptyList,
        isFalse,
      );
    });

    test('is true with shared contacts', () {
      expect(
        SharedContactsState.loaded(
          sharedContacts: [TestFactory.sharedContact()],
        ).isLoadedWithNoEmptyList,
        isTrue,
      );
    });
  });
}
