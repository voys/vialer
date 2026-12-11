import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/colltacts/contact_populator.dart';
import 'package:vialer/data/repositories/call_records/personal/recent_call_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/call_records/client/get_recent_client_calls.dart';
import 'package:vialer/presentation/features/recent/controllers/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../colltacts/feature_test_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockRecentCallRepository repository;
  late MockMetricsRepository metrics;
  late FakeCallerCubit caller;

  /// Pages of calls the repository returns, keyed by page number.
  late Map<int, List<CallRecord>> pages;

  setUp(() {
    pages = {};
    repository = MockRecentCallRepository();
    registerMock<RecentCallRepository>(repository);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    registerMock<CallRecordContactPopulator>(_PassThroughPopulator());
    caller = FakeCallerCubit();

    when(
      repository.getRecentCalls(
        page: anyNamed('page'),
        onlyMissedCalls: anyNamed('onlyMissedCalls'),
      ),
    ).thenAnswer(
      (invocation) async =>
          pages[invocation.namedArguments[#page] as int] ?? const [],
    );
  });

  Future<RecentCallsCubit> createLoadedCubit() async {
    final cubit = RecentCallsCubit(caller);
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  group('initial load', () {
    test('starts out loading the first page', () {
      final cubit = RecentCallsCubit(caller);
      addTearDown(cubit.close);

      expect(cubit.state, const LoadingInitialRecentCalls());
      expect(cubit.state.callRecords, isEmpty);
      expect(cubit.state.page, 1);
    });

    test('loads the first page with all calls', () async {
      pages[1] = [_call(day: 2), _call(day: 1)];

      final cubit = await createLoadedCubit();

      expect(cubit.state, isA<RecentCallsLoaded>());
      expect(cubit.state.page, 1);
      expect(cubit.state.callRecords.map((c) => c.id), ['day-2', 'day-1']);
      verify(
        repository.getRecentCalls(page: 1),
      ).called(1);
    });

    test('sorts the calls newest first', () async {
      pages[1] = [_call(day: 1), _call(day: 3), _call(day: 2)];

      final cubit = await createLoadedCubit();

      expect(
        cubit.state.callRecords.map((c) => c.id),
        ['day-3', 'day-2', 'day-1'],
      );
    });

    test('is loaded with an empty list when there are no calls', () async {
      final cubit = await createLoadedCubit();

      expect(cubit.state, const RecentCallsLoaded([], 1));
    });
  });

  group('loadMoreRecentCalls', () {
    test('appends the next page and remembers the page number', () async {
      pages[1] = [_call(day: 10), _call(day: 9)];
      pages[2] = [_call(day: 8), _call(day: 7)];
      final cubit = await createLoadedCubit();

      await cubit.loadMoreRecentCalls();

      expect(cubit.state, isA<RecentCallsLoaded>());
      expect(cubit.state.page, 2);
      expect(
        cubit.state.callRecords.map((c) => c.id),
        ['day-10', 'day-9', 'day-8', 'day-7'],
      );
    });

    test('emits loading more with the existing calls first', () async {
      pages[1] = [_call(day: 10)];
      pages[2] = [_call(day: 9)];
      final cubit = await createLoadedCubit();
      final existing = cubit.state.callRecords;

      final states = <RecentCallsState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      await cubit.loadMoreRecentCalls();
      await pumpEventQueue();

      expect(states.first, LoadingMoreRecentCalls(existing, 1));
      expect(states.last, isA<RecentCallsLoaded>());
    });

    test('drops calls that appear on both pages', () async {
      // A new call shifts every page by one, so the last call of page 1
      // comes back as the first call of page 2.
      final shifted = _call(day: 9);
      pages[1] = [_call(day: 10), shifted];
      pages[2] = [shifted, _call(day: 8)];
      final cubit = await createLoadedCubit();

      await cubit.loadMoreRecentCalls();

      expect(
        cubit.state.callRecords.map((c) => c.id),
        ['day-10', 'day-9', 'day-8'],
      );
    });

    test('does nothing while the first page is still loading', () async {
      final firstPage = Completer<List<CallRecord>>();
      when(
        repository.getRecentCalls(page: 1),
      ).thenAnswer((_) => firstPage.future);
      final cubit = RecentCallsCubit(caller);
      addTearDown(cubit.close);

      await cubit.loadMoreRecentCalls();
      firstPage.complete([]);
      await pumpEventQueue();

      verifyNever(
        repository.getRecentCalls(
          page: 2,
          onlyMissedCalls: anyNamed('onlyMissedCalls'),
        ),
      );
    });

    test('does not load the same page twice when called quickly', () async {
      pages[1] = [_call(day: 10)];
      pages[2] = [_call(day: 9)];
      final cubit = await createLoadedCubit();

      await Future.wait([
        cubit.loadMoreRecentCalls(),
        cubit.loadMoreRecentCalls(),
      ]);

      verify(
        repository.getRecentCalls(
          page: 2,
          onlyMissedCalls: anyNamed('onlyMissedCalls'),
        ),
      ).called(1);
      expect(cubit.state.page, 2);
    });

    test('stops loading after the maximum number of pages', () async {
      final cubit = await createLoadedCubit();

      for (var i = 0; i < 120; i++) {
        await cubit.loadMoreRecentCalls();
      }

      expect(cubit.state.page, 100);
      expect(cubit.state.maxPagesLoaded, isTrue);
      verifyNever(
        repository.getRecentCalls(
          page: 101,
          onlyMissedCalls: anyNamed('onlyMissedCalls'),
        ),
      );
    });
  });

  group('refreshRecentCalls', () {
    test('keeps showing the current calls while refreshing', () async {
      pages[1] = [_call(day: 10)];
      final cubit = await createLoadedCubit();
      final existing = cubit.state.callRecords;

      final states = <RecentCallsState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      await cubit.refreshRecentCalls();
      await pumpEventQueue();

      expect(states, [
        RefreshingRecentCalls(existing, 1),
        RecentCallsLoaded(existing, 1),
      ]);
    });

    test('starts over at the first page, discarding later pages', () async {
      pages[1] = [_call(day: 10)];
      pages[2] = [_call(day: 9)];
      final cubit = await createLoadedCubit();
      await cubit.loadMoreRecentCalls();

      pages[1] = [_call(day: 11), _call(day: 10)];
      await cubit.refreshRecentCalls();

      expect(cubit.state.page, 1);
      expect(cubit.state.callRecords.map((c) => c.id), ['day-11', 'day-10']);
    });

    test('drops calls that no longer exist', () async {
      pages[1] = [_call(day: 10), _call(day: 9)];
      final cubit = await createLoadedCubit();

      pages[1] = [_call(day: 10)];
      await cubit.refreshRecentCalls();

      expect(cubit.state.callRecords.map((c) => c.id), ['day-10']);
    });
  });

  group('onlyMissedCalls', () {
    test('is off by default', () async {
      final cubit = await createLoadedCubit();

      expect(cubit.onlyMissedCalls, isFalse);
    });

    test('only fetches missed calls after refreshing', () async {
      final cubit = await createLoadedCubit();

      cubit.onlyMissedCalls = true;
      await cubit.refreshRecentCalls();

      verify(
        repository.getRecentCalls(page: 1, onlyMissedCalls: true),
      ).called(1);
    });

    test('also applies to loading more pages', () async {
      final cubit = await createLoadedCubit();
      cubit.onlyMissedCalls = true;
      await cubit.refreshRecentCalls();

      await cubit.loadMoreRecentCalls();

      verify(
        repository.getRecentCalls(page: 2, onlyMissedCalls: true),
      ).called(1);
    });
  });

  test('call places the call with recents as the origin', () async {
    final cubit = await createLoadedCubit();

    await cubit.call(TestFactory.mobileNumber);

    expect(caller.calls, [(TestFactory.mobileNumber, CallOrigin.recents)]);
  });

  test('copyNumber copies the number to the clipboard and tracks it', () async {
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final cubit = await createLoadedCubit();

    cubit.copyNumber(TestFactory.mobileNumber);
    await pumpEventQueue();

    expect(copied, TestFactory.mobileNumber);
    verify(metrics.track('number-copied')).called(1);
  });

  group('ClientCallsCubit', () {
    late MockGetRecentClientCallsUseCase getClientCalls;

    setUp(() {
      getClientCalls = MockGetRecentClientCallsUseCase();
      registerMock<GetRecentClientCallsUseCase>(getClientCalls);
      when(
        getClientCalls(
          page: anyNamed('page'),
          onlyMissedCalls: anyNamed('onlyMissedCalls'),
        ),
      ).thenAnswer((invocation) async {
        final page = invocation.namedArguments[#page] as int;
        return [
          TestFactory.clientCallRecord(
            id: 'client-$page',
            date: DateTime(2026, 1, 30 - page),
          ).withContact(),
        ];
      });
    });

    test('loads client calls instead of personal calls', () async {
      final cubit = ClientCallsCubit(caller);
      addTearDown(cubit.close);
      await pumpEventQueue();

      expect(cubit.state.callRecords.map((c) => c.id), ['client-1']);
      verifyNever(
        repository.getRecentCalls(
          page: anyNamed('page'),
          onlyMissedCalls: anyNamed('onlyMissedCalls'),
        ),
      );
    });

    test('pages and filters client calls', () async {
      final cubit = ClientCallsCubit(caller);
      addTearDown(cubit.close);
      await pumpEventQueue();

      cubit.onlyMissedCalls = true;
      await cubit.refreshRecentCalls();
      await cubit.loadMoreRecentCalls();

      verify(getClientCalls(onlyMissedCalls: true)).called(1);
      verify(getClientCalls(page: 2, onlyMissedCalls: true)).called(1);
      expect(
        cubit.state.callRecords.map((c) => c.id),
        ['client-1', 'client-2'],
      );
    });
  });
}

CallRecord _call({required int day, bool answered = true}) =>
    TestFactory.callRecord(
      id: 'day-$day',
      date: DateTime(2026, 1, day),
      answered: answered,
    );

class _PassThroughPopulator extends Fake implements CallRecordContactPopulator {
  @override
  Future<List<CallRecordWithContact>> populate(
    List<CallRecord> callRecords,
  ) async => callRecords.map((record) => record.withContact(null)).toList();
}
