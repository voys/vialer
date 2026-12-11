import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/presentation/features/recent/widgets/item.dart';
import 'package:vialer/presentation/features/recent/widgets/list.dart';
import 'package:vialer/presentation/features/recent/widgets/popup_menu.dart';

import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../../colltacts/feature_test_utils.dart';

void main() {
  late List<String> called;
  late List<String> copied;
  late int refreshes;
  late int loadMoreRequests;

  setUp(() async {
    called = [];
    copied = [];
    refreshes = 0;
    loadMoreRequests = 0;
    await registerFeatureDependencies();
  });

  Future<void> pumpList(
    WidgetTester tester,
    List<CallRecord> callRecords, {
    bool isLoadingInitial = false,
  }) async {
    final cubits = ColltactCubits();
    addTearDown(cubits.close);

    await tester.pumpLocalizedWidget(
      cubits.provide(
        RecentCallsList(
          listPadding: EdgeInsets.zero,
          snackBarPadding: EdgeInsets.zero,
          callRecords: callRecords,
          isLoadingInitial: isLoadingInitial,
          onRefresh: () async => refreshes++,
          onCallPressed: called.add,
          onCopyPressed: copied.add,
          loadMoreCalls: () => loadMoreRequests++,
          manualRefresher: ManualRefresher(),
        ),
      ),
    );
    await tester.pump();
  }

  CallRecord call(DateTime date, {String? number}) => TestFactory.callRecord(
    date: date,
    caller: TestFactory.callParty(number: number ?? TestFactory.phoneNumber()),
  );

  List<DateTime> headerDates(WidgetTester tester) => tester
      .widgetList<RecentCallHeader>(find.byType(RecentCallHeader))
      .map((header) => header.date)
      .toList();

  testWidgets('shows a loading indicator while loading', (tester) async {
    await pumpList(tester, [], isLoadingInitial: true);

    expect(find.text('Loading your call history...'), findsOneWidget);
  });

  testWidgets('explains that there are no calls', (tester) async {
    await pumpList(tester, []);

    expect(find.text('No call history'), findsOneWidget);
  });

  testWidgets('starts each day with a header', (tester) async {
    final first = DateTime(2026, 3, 4, 15);
    final second = DateTime(2026, 3, 4, 9);
    final third = DateTime(2026, 3, 3, 18);

    await pumpList(tester, [call(first), call(second), call(third)]);

    expect(headerDates(tester), [first, third]);
    expect(find.byType(RecentCallItem), findsNWidgets(3));
  });

  testWidgets('calls the number of a call when tapped', (tester) async {
    await pumpList(tester, [
      call(DateTime(2026, 3, 4), number: TestFactory.mobileNumber),
    ]);

    await tester.tap(find.text(TestFactory.mobileNumber));

    expect(called, [TestFactory.mobileNumber]);
  });

  testWidgets('copies the number and confirms it', (tester) async {
    await pumpList(tester, [
      call(DateTime(2026, 3, 4), number: TestFactory.mobileNumber),
    ]);

    await tester.tap(find.byType(PopupMenuButton<RecentCallMenuAction>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy'));
    await tester.pump();

    expect(copied, [TestFactory.mobileNumber]);
    expect(find.text('Phone number copied'), findsOneWidget);
  });

  testWidgets('loads more calls when scrolled near the end', (tester) async {
    await pumpList(tester, [
      for (var i = 0; i < 30; i++) call(DateTime(2026, 3, 4, 12, 30 - i)),
    ]);
    expect(loadMoreRequests, 0);

    await tester.drag(find.byType(ListView), const Offset(0, -10000));
    await tester.pump();

    expect(loadMoreRequests, greaterThan(0));
  });

  testWidgets('refreshes when pulled down', (tester) async {
    await pumpList(tester, [call(DateTime(2026, 3, 4))]);

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(refreshes, 1);
  });

  testWidgets('refreshes when the app is resumed', (tester) async {
    await pumpList(tester, [call(DateTime(2026, 3, 4))]);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(refreshes, 1);
  });
}
