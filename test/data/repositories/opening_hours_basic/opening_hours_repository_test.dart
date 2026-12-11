import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/opening_hours_basic/opening_hours.dart';
import 'package:vialer/data/repositories/opening_hours_basic/opening_hours_repository.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../chopper_responses.dart';

void main() {
  late MockOpeningHoursService service;
  late OpeningHoursRepository repository;

  final user = TestFactory.user(
    client: TestFactory.client(uuid: 'client-uuid'),
  );

  setUp(() {
    provideDummyResponses();
    service = MockOpeningHoursService();
    repository = OpeningHoursRepository(service);
  });

  void stubModules(Map<String, dynamic> body) => when(
    service.getOpeningHoursModules(clientUuid: 'client-uuid'),
  ).thenAnswer((_) async => successResponse(body));

  test('maps the modules with work hours and holidays', () async {
    stubModules({
      'count': 1,
      'items': [
        {
          'id': 'module-id',
          'name': 'Main office',
          'work_hours': [
            {
              'day_of_week': 1,
              'time_start': '09:00:00',
              'time_end': '17:30:00',
            },
            {'day_of_week': 6, 'time_start': null, 'time_end': null},
          ],
          'holidays': [
            {'id': 'holiday-id', 'country': 'NL'},
          ],
        },
      ],
    });

    final modules = await repository.getModules(user: user);

    expect(modules, [
      const OpeningHoursModule(
        id: 'module-id',
        name: 'Main office',
        openingHours: [
          OpeningHours(
            dayOfWeek: 1,
            timeStart: TimeOfDay(hour: 9, minute: 0),
            timeEnd: TimeOfDay(hour: 17, minute: 30),
          ),
          OpeningHours(dayOfWeek: 6),
        ],
        holidays: [Holiday(id: 'holiday-id', country: 'NL')],
      ),
    ]);
  });

  test('defaults work hours and holidays to empty', () async {
    stubModules({
      'count': 1,
      'items': [
        {'id': 'module-id', 'name': 'Main office'},
      ],
    });

    final module = (await repository.getModules(user: user)).single;

    expect(module.openingHours, isEmpty);
    expect(module.holidays, isEmpty);
  });

  test('is empty when the count is zero', () async {
    stubModules({'count': 0});

    expect(await repository.getModules(user: user), isEmpty);
  });

  test('is empty when the request fails', () async {
    when(
      service.getOpeningHoursModules(clientUuid: anyNamed('clientUuid')),
    ).thenAnswer((_) async => errorResponse(403));

    expect(await repository.getModules(user: user), isEmpty);
  });
}
