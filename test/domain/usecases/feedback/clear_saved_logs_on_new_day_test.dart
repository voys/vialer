import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/domain/usecases/feedback/clear_saved_logs_on_new_day.dart';

import '../../../utils/dependency_locator.dart';

void main() {
  late StorageRepository storage;

  setUp(() async {
    storage = await registerInMemoryStorage();
  });

  String logLine(DateTime time, [String message = 'Started']) =>
      '[$time]  INFO  Logger: $message';

  test('keeps the logs of today', () async {
    final logs = [
      logLine(DateTime.now().subtract(const Duration(days: 1))),
      logLine(DateTime.now()),
    ].join('\n');
    storage.logs = logs;

    await ClearSavedLogsOnNewDayUseCase()();

    expect(storage.logs, logs);
  });

  test('clears the logs when the last one was from yesterday', () async {
    storage.logs = logLine(DateTime.now().subtract(const Duration(days: 1)));

    await ClearSavedLogsOnNewDayUseCase()();

    expect(storage.logs, isNull);
  });

  test('does nothing without logs', () async {
    await ClearSavedLogsOnNewDayUseCase()();

    expect(storage.logs, isNull);
  });

  for (final line in ['Started without a time', '[not a time] Started']) {
    test('keeps logs when the time cannot be read from "$line"', () async {
      storage.logs = line;

      await ClearSavedLogsOnNewDayUseCase()();

      expect(storage.logs, line);
    });
  }
}
