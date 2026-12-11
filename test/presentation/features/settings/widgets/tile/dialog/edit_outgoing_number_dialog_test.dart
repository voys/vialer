import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/dialog/edit_outgoing_number_dialog.dart';

import '../../../../../../test_factory.dart';
import '../../../../../../utils/widget_test_wrapper.dart';

void main() {
  final sales = TestFactory.outgoingNumber(description: 'Sales');
  final support = TestFactory.outgoingNumber(description: 'Support');
  final finance = TestFactory.outgoingNumber(description: 'Finance');

  late User user;

  setUp(() {
    user = TestFactory.user(
      client: TestFactory.client(outgoingNumbers: [sales, support, finance]),
    );
  });

  Future<Future<OutgoingNumber?>> showEditDialog(
    WidgetTester tester, {
    OutgoingNumber? initialValue,
    Iterable<OutgoingNumber> recentOutgoingNumbers = const [],
  }) async {
    await tester.pumpLocalizedWidget(const SizedBox());
    final result = showDialog<OutgoingNumber>(
      context: tester.element(find.byType(SizedBox)),
      builder: (_) => EditOutgoingNumberDialog(
        initialValue: initialValue ?? sales,
        user: user,
        recentOutgoingNumbers: recentOutgoingNumbers,
      ),
    );
    await tester.pumpAndSettle();
    return result;
  }

  Future<void> openDropdown(WidgetTester tester) async {
    await tester.tap(find.byType(DropdownButtonFormField<OutgoingNumber>));
    await tester.pumpAndSettle();
  }

  VoidCallback? onSave(WidgetTester tester) => tester
      .widget<TextButton>(find.widgetWithText(TextButton, 'Save'))
      .onPressed;

  testWidgets('selects the current number', (tester) async {
    await showEditDialog(tester, initialValue: support);

    expect(find.text('Support'), findsOneWidget);
    expect(find.text('Sales'), findsNothing);
  });

  testWidgets('selects nothing when the current number is unknown', (
    tester,
  ) async {
    await showEditDialog(tester, initialValue: TestFactory.outgoingNumber());

    expect(find.text('Sales'), findsNothing);
    expect(find.text('Support'), findsNothing);
  });

  testWidgets('cannot save until another number is picked', (tester) async {
    await showEditDialog(tester);

    expect(onSave(tester), isNull);
  });

  testWidgets('offers suppressing the number and every client number', (
    tester,
  ) async {
    await showEditDialog(tester);

    await openDropdown(tester);

    expect(find.text('Your number will not be visible'), findsWidgets);
    expect(find.text('Support'), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Recently chosen'), findsNothing);
  });

  testWidgets('saves the picked number', (tester) async {
    final result = await showEditDialog(tester);

    await openDropdown(tester);
    await tester.tap(find.text('Finance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(await result, finance);
  });

  testWidgets('saves suppressing the number', (tester) async {
    final result = await showEditDialog(tester);

    await openDropdown(tester);
    await tester.tap(find.text('Your number will not be visible').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(await result, const OutgoingNumber.suppressed());
  });

  testWidgets('lists recent numbers once, in their own section', (
    tester,
  ) async {
    await showEditDialog(tester, recentOutgoingNumbers: [finance]);

    await openDropdown(tester);

    expect(find.text('Recently chosen'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Support'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Finance')).dy,
      lessThan(tester.getTopLeft(find.text('Other')).dy),
    );
  });
}
