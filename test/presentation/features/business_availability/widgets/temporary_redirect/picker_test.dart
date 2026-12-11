import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/presentation/features/business_availability/widgets/temporary_redirect/explanation.dart';
import 'package:vialer/presentation/features/business_availability/widgets/temporary_redirect/picker.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  final sales = TemporaryRedirectDestination.voicemail(
    TestFactory.voicemailAccount(name: 'Sales'),
  );
  final support = TemporaryRedirectDestination.voicemail(
    TestFactory.voicemailAccount(name: 'Support', description: 'After hours'),
  );

  late List<(TemporaryRedirectDestination, DateTime)> started;
  late int timesStopped;
  late int timesCancelled;

  setUp(() {
    started = [];
    timesStopped = 0;
    timesCancelled = 0;
  });

  Future<void> pumpPicker(
    WidgetTester tester, {
    TemporaryRedirect? activeRedirect,
    Iterable<TemporaryRedirectDestination>? destinations,
    Future<void> Function(TemporaryRedirectDestination, DateTime)? onStart,
    bool canStop = false,
  }) async {
    await tester.pumpLocalizedWidget(
      TemporaryRedirectPicker(
        activeRedirect: activeRedirect,
        availableDestinations: destinations ?? [sales, support],
        onStart:
            onStart ??
            (destination, until) async => started.add((destination, until)),
        onStop: canStop ? () async => timesStopped++ : null,
        onCancel: () => timesCancelled++,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  String explanation(WidgetTester tester) => tester
      .widget<RichText>(
        find.descendant(
          of: find.byType(TemporaryRedirectExplanation),
          matching: find.byType(RichText),
        ),
      )
      .text
      .toPlainText();

  testWidgets('selects the first destination to start a redirect', (
    tester,
  ) async {
    await pumpPicker(tester);

    expect(find.text('Sales'), findsOneWidget);
    expect(explanation(tester), contains(' Sales '));
    expect(find.text('Start redirect'), findsOneWidget);
    expect(find.text('Stop ongoing redirect'), findsNothing);
  });

  testWidgets('starts until an hour from now by default', (tester) async {
    await pumpPicker(tester);
    final before = DateTime.now();

    await tapText(tester, 'Start redirect');

    expect(started.single.$1, sales);
    expect(
      started.single.$2.difference(before).inMinutes,
      inInclusiveRange(58, 60),
    );
  });

  testWidgets('starts with another chosen destination', (tester) async {
    await pumpPicker(tester);

    await tapText(tester, 'Sales');
    await tapText(tester, 'Support - After hours');
    await tapText(tester, 'Start redirect');

    expect(started.single.$1, support);
    expect(explanation(tester), contains(' Support - After hours '));
  });

  testWidgets('changes an active redirect', (tester) async {
    final endsAt = DateTime.now().add(const Duration(days: 2));
    await pumpPicker(
      tester,
      activeRedirect: TestFactory.temporaryRedirect(
        destination: support,
        endsAt: endsAt,
      ),
      canStop: true,
    );

    expect(find.text('Support - After hours'), findsOneWidget);
    await tapText(tester, 'Change redirect');

    expect(started.single.$1, support);
    expect(started.single.$2, endsAt);
  });

  testWidgets('stops an active redirect', (tester) async {
    await pumpPicker(
      tester,
      activeRedirect: TestFactory.temporaryRedirect(destination: sales),
      canStop: true,
    );

    await tapText(tester, 'Stop ongoing redirect');

    expect(timesStopped, 1);
  });

  testWidgets('cancels', (tester) async {
    await pumpPicker(tester);

    await tapText(tester, 'Cancel');

    expect(timesCancelled, 1);
    expect(started, isEmpty);
  });

  testWidgets('cannot start without any voicemail', (tester) async {
    await pumpPicker(tester, destinations: []);

    expect(find.text('No voicemail found'), findsOneWidget);
    expect(
      find.textContaining('Please add a voicemail in', findRichText: true),
      findsOneWidget,
    );
    await tapText(tester, 'Start redirect');

    expect(started, isEmpty);
  });

  testWidgets('cannot start again while starting', (tester) async {
    final response = Completer<void>();
    var timesStarted = 0;
    await pumpPicker(
      tester,
      onStart: (_, _) {
        timesStarted++;
        return response.future;
      },
    );

    await tapText(tester, 'Start redirect');
    await tapText(tester, 'Start redirect');
    expect(timesStarted, 1);

    response.complete();
    await tester.pumpAndSettle();
    await tapText(tester, 'Start redirect');
    expect(timesStarted, 2);
  });
}
