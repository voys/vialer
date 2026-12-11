import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/colltact_tab.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/events/colleague_list_did_change.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart'
    as voipgrid;
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/colltacts/controllers/colleagues/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/contacts/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/shared_contacts/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../feature_test_utils.dart';

void main() {
  late EventBus eventBus;
  late MockMetricsRepository metrics;

  Future<ColltactsTabsCubit> createCubit({
    Permissions permissions = const {},
  }) async {
    eventBus = await registerFeatureDependencies(
      user: TestFactory.user(permissions: permissions),
    );
    metrics = dependencyLocator<MetricsRepository>() as MockMetricsRepository;
    when(
      (dependencyLocator<PermissionRepository>() as MockPermissionRepository)
          .getPermissionStatus(Permission.contacts),
    ).thenAnswer((_) async => PermissionStatus.granted);

    final caller = FakeCallerCubit();
    final contacts = ContactsCubit(caller);
    final colleagues = ColleaguesCubit(caller);
    final sharedContacts = SharedContactsCubit(caller);
    final cubit = ColltactsTabsCubit(contacts, colleagues, sharedContacts);
    addTearDown(() async {
      await cubit.close();
      await contacts.close();
      await colleagues.close();
      await sharedContacts.close();
      await caller.close();
    });
    await pumpEventQueue();
    return cubit;
  }

  Future<ColltactsTabsCubit> createCubitWithColleagues() => createCubit(
    permissions: {voipgrid.Permission.canViewColleagues},
  );

  group('tabs', () {
    test('hides colleagues without the permission to view them', () async {
      final cubit = await createCubit();

      expect(cubit.state, [ColltactTab.contacts, ColltactTab.sharedContact]);
    });

    test('shows colleagues with the permission to view them', () async {
      final cubit = await createCubitWithColleagues();

      expect(cubit.state, [
        ColltactTab.contacts,
        ColltactTab.sharedContact,
        ColltactTab.colleagues,
      ]);
    });

    test('hides colleagues once it turns out there are none', () async {
      final cubit = await createCubitWithColleagues();

      eventBus.broadcast(const ColleagueListDidChangeEvent([]));
      await pumpEventQueue();

      expect(cubit.state, [ColltactTab.contacts, ColltactTab.sharedContact]);
    });

    test('shows colleagues again once there are some', () async {
      final cubit = await createCubitWithColleagues();
      eventBus.broadcast(const ColleagueListDidChangeEvent([]));
      await pumpEventQueue();

      eventBus.broadcast(
        ColleagueListDidChangeEvent([TestFactory.colleague()]),
      );
      await pumpEventQueue();

      expect(cubit.state, contains(ColltactTab.colleagues));
    });
  });

  group('getStoredTabAsIndex', () {
    test('is the contacts tab when nothing was stored', () async {
      final cubit = await createCubitWithColleagues();

      expect(cubit.getStoredTabAsIndex(), 0);
    });

    test('is the index of the stored tab', () async {
      final cubit = await createCubitWithColleagues();
      dependencyLocator<StorageRepository>().currentColltactTab =
          ColltactTab.colleagues;

      expect(cubit.getStoredTabAsIndex(), 2);
    });

    test('falls back to the first tab when the stored tab is hidden', () async {
      final cubit = await createCubit();
      dependencyLocator<StorageRepository>().currentColltactTab =
          ColltactTab.colleagues;

      expect(cubit.getStoredTabAsIndex(), 0);
    });
  });

  test('storeCurrentTab stores the tab at the index', () async {
    final cubit = await createCubitWithColleagues();

    cubit.storeCurrentTab(1);

    expect(
      dependencyLocator<StorageRepository>().currentColltactTab,
      ColltactTab.sharedContact,
    );
  });

  test('trackTabSelected tracks the tab at the index', () async {
    final cubit = await createCubitWithColleagues();

    cubit
      ..trackTabSelected(0)
      ..trackTabSelected(1)
      ..trackTabSelected(2);

    verifyInOrder([
      metrics.track('contacts-tab-selected'),
      metrics.track('shared-contacts-tab-selected'),
      metrics.track('colleague-tab-selected'),
    ]);
  });
}
