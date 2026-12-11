import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/opening_hours_basic/opening_hours.dart';

OpeningHours _parse({String? start, String? end}) => OpeningHours.fromJson({
  'day_of_week': 1,
  'time_start': start,
  'time_end': end,
});

void main() {
  group('OpeningHours', () {
    test('reads 24 hour times', () {
      final hours = _parse(start: '08:30:00', end: '17:45:00');

      expect(hours.dayOfWeek, 1);
      expect(hours.timeStart, const TimeOfDay(hour: 8, minute: 30));
      expect(hours.timeEnd, const TimeOfDay(hour: 17, minute: 45));
    });

    test('reads times without leading zeros', () {
      expect(
        _parse(start: '9:05:00').timeStart,
        const TimeOfDay(hour: 9, minute: 5),
      );
    });

    test('reads midnight', () {
      expect(
        _parse(start: '00:00:00').timeStart,
        const TimeOfDay(hour: 0, minute: 0),
      );
    });

    test('reads missing times as null', () {
      final hours = _parse();

      expect(hours.timeStart, isNull);
      expect(hours.timeEnd, isNull);
    });

    test('writes times as zero padded hh:mm:00', () {
      final json = const OpeningHours(
        dayOfWeek: 2,
        timeStart: TimeOfDay(hour: 8, minute: 5),
      ).toJson();

      expect(json, {
        'day_of_week': 2,
        'time_start': '08:05:00',
        'time_end': null,
      });
    });

    test('round trips through JSON', () {
      const hours = OpeningHours(
        dayOfWeek: 5,
        timeStart: TimeOfDay(hour: 8, minute: 0),
        timeEnd: TimeOfDay(hour: 17, minute: 30),
      );

      expect(OpeningHours.fromJson(hours.toJson()), hours);
    });
  });

  group('OpeningHoursModule', () {
    test('reads work hours and holidays', () {
      final module = OpeningHoursModule.fromJson({
        'id': 'oh',
        'name': 'Office',
        'work_hours': [
          {'day_of_week': 1, 'time_start': '09:00:00', 'time_end': '17:00:00'},
        ],
        'holidays': [
          {'id': 'h', 'country': 'NL'},
        ],
      });

      expect(module.openingHours.single.dayOfWeek, 1);
      expect(module.holidays.single, const Holiday(id: 'h', country: 'NL'));
    });

    test('defaults missing work hours and holidays to empty', () {
      final module = OpeningHoursModule.fromJson({
        'id': 'oh',
        'name': 'Office',
      });

      expect(module.openingHours, isEmpty);
      expect(module.holidays, isEmpty);
    });

    test('round trips through a JSON string', () {
      const module = OpeningHoursModule(
        id: 'oh',
        name: 'Office',
        openingHours: [
          OpeningHours(
            dayOfWeek: 1,
            timeStart: TimeOfDay(hour: 9, minute: 0),
            timeEnd: TimeOfDay(hour: 17, minute: 0),
          ),
        ],
        holidays: [Holiday(id: 'h', country: 'NL')],
      );

      expect(
        OpeningHoursModule.fromJson(
          jsonDecode(jsonEncode(module)) as Map<String, dynamic>,
        ),
        module,
      );
    });
  });
}
