import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/business_availability/widgets/temporary_redirect/date_field.dart';

import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  const timeInPast =
      'Chosen time is in the past. Please choose a future end time.';

  late ValueNotifier<DateTime?> notifier;

  setUp(() {
    notifier = ValueNotifier(null);
  });

  Future<void> pumpField(WidgetTester tester, {DateTime? initialDate}) async {
    await tester.pumpLocalizedWidget(
      DateField(notifier: notifier, initialDate: initialDate),
    );
    await tester.pump();
  }

  String date(DateTime value) =>
      DateFormat('E. dd-MM-yyyy', 'en').format(value);

  String time(DateTime value) => DateFormat.Hm('en').format(value);

  /// Picks [hour]:[minute] using the keyboard mode of the time picker.
  Future<void> pickTime(WidgetTester tester, int hour, int minute) async {
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    final hourOfPeriod = hour % 12 == 0 ? 12 : hour % 12;
    await tester.enterText(fields.at(0), '$hourOfPeriod');
    await tester.enterText(fields.at(1), '$minute'.padLeft(2, '0'));
    await tester.tap(find.text(hour < 12 ? 'AM' : 'PM'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('defaults to an hour from now', (tester) async {
    final expected = DateTime.now().add(const Duration(hours: 1));

    await pumpField(tester);

    // The minute can change while pumping, so the shown time is checked
    // against what the field picked.
    expect(
      notifier.value!.difference(expected).inSeconds.abs(),
      lessThan(5),
    );
    expect(find.text(date(notifier.value!)), findsOneWidget);
    expect(find.text(time(notifier.value!)), findsOneWidget);
  });

  testWidgets('starts at the given date', (tester) async {
    final initial = DateTime.now().add(const Duration(days: 3));

    await pumpField(tester, initialDate: initial);

    expect(find.text(date(initial)), findsOneWidget);
    expect(find.text(time(initial)), findsOneWidget);
    expect(notifier.value, initial);
    expect(find.text(timeInPast), findsNothing);
  });

  testWidgets('changes the time', (tester) async {
    final initial = DateTime.now().add(const Duration(days: 3));
    await pumpField(tester, initialDate: initial);

    await tester.tap(find.text(time(initial)));
    await tester.pumpAndSettle();
    await pickTime(tester, 9, 30);

    final expected = initial.copyWith(hour: 9, minute: 30);
    expect(find.text('09:30'), findsOneWidget);
    expect(notifier.value, expected);
  });

  testWidgets('shows an error for a time in the past', (tester) async {
    final now = DateTime.now();
    // Late today, so that midnight today is certainly in the past.
    final initial = DateTime(now.year, now.month, now.day, 23, 59);
    await pumpField(tester, initialDate: initial);

    await tester.tap(find.text(time(initial)));
    await tester.pumpAndSettle();
    await pickTime(tester, 0, 0);

    expect(find.text(timeInPast), findsOneWidget);
    expect(notifier.value, isNull);
  });

  testWidgets('keeps the time when the picker is cancelled', (tester) async {
    final initial = DateTime.now().add(const Duration(days: 3));
    await pumpField(tester, initialDate: initial);

    await tester.tap(find.text(time(initial)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(notifier.value, initial);
  });

  testWidgets('asks for the date and then the time on the first edit', (
    tester,
  ) async {
    final initial = DateTime.now().add(const Duration(days: 3));
    await pumpField(tester, initialDate: initial);

    await tester.tap(find.text(date(initial)));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(date(initial)));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsNothing);
  });
}
