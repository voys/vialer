import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';

import 'loggable.dart';

part 'automatic_retry.freezed.dart';

class AutomaticRetry with Loggable {
  AutomaticRetry({required this.schedule, this.name});

  factory AutomaticRetry.http(String name) => AutomaticRetry(
    schedule: RetrySchedule.http,
    name: name,
  );
  final _timers = <Timer>[];

  /// The [schedule] provided is relative to the first time it is run, not the
  /// previous retry attempt.
  final List<Duration> schedule;

  /// If a name is provided, logging will be performed when the task fails.
  final String? name;

  /// Will automatically retry the provided task, according to the given
  /// schedule.
  ///
  /// If every run in the schedule fails, [AutomaticRetryMaximumAttemptsReached]
  /// will be thrown.
  ///
  /// Set [runImmediately] to `false` for the first attempt to occur at the
  /// first entry in the schedule, rather than immediately.
  Future<T> run<T>(
    Future<AutomaticRetryTaskOutput<T>> Function() task, {
    bool runImmediately = true,
  }) async {
    _timers.cancelAll();

    if (!runImmediately && schedule.isEmpty) {
      throw ArgumentError(
        'You must either provide a schedule, or enable run immediately, '
        'otherwise nothing will ever execute.',
      );
    }

    if (runImmediately) {
      final output = await task();

      if (output.result == AutomaticRetryTaskResult.success) {
        return output.data;
      }

      if (schedule.isEmpty) {
        _logTaskAsFailed(runImmediately: runImmediately);
        throw AutomaticRetryMaximumAttemptsReached();
      }
    }

    final completer = Completer<T>();

    _scheduleTimers<T>(task, completer, runImmediately: runImmediately);

    return completer.future;
  }

  void _scheduleTimers<T>(
    Future<AutomaticRetryTaskOutput<dynamic>> Function() task,
    Completer<dynamic> completer, {
    required bool runImmediately,
  }) {
    // Counted rather than checking for active timers, because overdue timers
    // can all start before any of their tasks finishes.
    var attemptsLeft = schedule.length;

    for (final duration in schedule) {
      final timer = Timer(duration, () async {
        AutomaticRetryTaskOutput<dynamic>? output;
        try {
          output = await task();
        } on Object catch (e) {
          // Counts as a failed attempt, otherwise the run never ends.
          logger.warning('AutomaticRetryTask [$name] attempt failed: $e');
        }
        attemptsLeft--;
        if (completer.isCompleted) return;

        if (output?.result == AutomaticRetryTaskResult.success) {
          _timers.cancelAll();
          completer.complete(output!.data as T);
        } else if (attemptsLeft == 0) {
          completer.completeError(AutomaticRetryMaximumAttemptsReached());
          _logTaskAsFailed(runImmediately: runImmediately);
        }
      });

      _timers.add(timer);
    }
  }

  void _logTaskAsFailed({required bool runImmediately}) {
    if (name != null) {
      final attempts = runImmediately ? schedule.length + 1 : schedule.length;

      logger.warning(
        'AutomaticRetryTask [$name] has failed after [$attempts] attempts.',
      );
    }
  }
}

extension on List<Timer> {
  void cancelAll() {
    forEach((timer) => timer.cancel());
    clear();
  }
}

/// Indicates that the retry task has reached the maximum number of attempts
/// and will stop trying any further.
class AutomaticRetryMaximumAttemptsReached implements Exception {}

class RetrySchedule {
  /// This is a sensible default schedule for http requests, for other uses
  /// you likely want to use a custom schedule.
  static const http = [
    Duration(seconds: 1),
    Duration(seconds: 3),
    Duration(seconds: 5),
  ];
}

/// Contains the result of an individual task, the task must provide both the
/// [AutomaticRetryTaskResult] and the data that it should output.
@freezed
abstract class AutomaticRetryTaskOutput<T> with _$AutomaticRetryTaskOutput<T> {
  const factory AutomaticRetryTaskOutput({
    required T data,
    required AutomaticRetryTaskResult result,
  }) = _AutomaticRetryTaskOutput;

  factory AutomaticRetryTaskOutput.success(T data) => AutomaticRetryTaskOutput(
    data: data,
    result: AutomaticRetryTaskResult.success,
  );

  factory AutomaticRetryTaskOutput.fail(T data) => AutomaticRetryTaskOutput(
    data: data,
    result: AutomaticRetryTaskResult.fail,
  );
}

enum AutomaticRetryTaskResult {
  success,
  fail,
}
