import 'package:test/test.dart';
import 'package:vialer/presentation/util/reconnection_strategy.dart';

void main() {
  test(
    'It generates a valid reconnection strategy schedule without jitter',
    () async {
      final schedule = ReconnectionStrategy(defaultPattern).schedule;

      expect(
        schedule,
        [
          _fromSeconds(10),
          _fromSeconds(12.5),
          _fromSeconds(15.625),
          _fromSeconds(19.53125),
          _fromSeconds(24.4140625),
          _fromSeconds(30.517578125),
          _fromSeconds(38.14697265625),
          _fromSeconds(47.6837158203125),
          _fromSeconds(59.604644775390625),
          _fromSeconds(74.50580596923828),
        ],
      );
    },
  );

  test('It can provide the delay for a specific attempt', () async {
    final strategy = ReconnectionStrategy(defaultPattern);

    expect(strategy.delayFor(), _fromSeconds(10));
    strategy.increment();
    expect(strategy.delayFor(), _fromSeconds(12.5));
  });

  test('Will stop increasing when exceeding max back off', () async {
    final strategy = ReconnectionStrategy(defaultPattern);

    expect(strategy.delayFor(), _fromSeconds(10));
    for (var i = 0; i <= 100; i++) {
      strategy.increment();
    }
    expect(strategy.delayFor(), _fromSeconds(74.50580596923828));
  });

  test('Jitter provides different values', () async {
    final pattern = defaultPattern.copyWith(
      jitter: true,
      jitterMaxPercent: 30,
    );

    final schedules = <Duration>[];

    const generateAmount = 500;

    for (var i = 0; i < generateAmount; i++) {
      schedules.add(ReconnectionStrategy(pattern).schedule.first);
    }

    // We're basically finding all the unique values and asserting that
    // there is more than 1 of them which is expected if we're applying jitter.
    // It is technically possible that this test could fail but that would
    // require generating the same value [generateAmount] times which is
    // very unlikely.
    expect(schedules.toSet().toList().length, greaterThan(1));
  });

  test(
    'It does not throw an exception when attempts matches schedule size',
    () async {
      final strategy = ReconnectionStrategy(defaultPattern);
      strategy.delayFor();
      strategy.increment(amount: 10);
      strategy.delayFor();
    },
  );

  test('reset starts the schedule over', () {
    final strategy = ReconnectionStrategy(defaultPattern)..increment(amount: 3);

    strategy.reset();

    expect(strategy.attempts, 0);
    expect(strategy.delayFor(), _fromSeconds(10));
  });

  test('the schedule has one entry per allowed back off', () {
    final strategy = ReconnectionStrategy(
      defaultPattern.copyWith(maxBackOff: 3, backOff: 2),
    );

    expect(strategy.schedule, [
      _fromSeconds(10),
      _fromSeconds(20),
      _fromSeconds(40),
    ]);
  });

  test('jitter only ever increases a delay, by less than the maximum', () {
    final pattern = defaultPattern.copyWith(jitter: true, jitterMaxPercent: 30);
    final withoutJitter = ReconnectionStrategy(defaultPattern).schedule;

    for (var i = 0; i < 100; i++) {
      final schedule = ReconnectionStrategy(pattern).schedule;

      for (var attempt = 0; attempt < schedule.length; attempt++) {
        final base = withoutJitter[attempt].inMicroseconds;
        expect(
          schedule[attempt].inMicroseconds,
          inInclusiveRange(base - 1000, base * 1.3),
        );
      }
    }
  });

  test('the default strategy starts at ten seconds with jitter', () {
    final pattern = ReconnectionStrategy.defaultStrategy.params;

    expect(pattern.initialDelay, const Duration(seconds: 10));
    expect(pattern.jitter, isTrue);
  });
}

const defaultPattern = RetryPattern(initialDelay: Duration(seconds: 10));

Duration _fromSeconds(double seconds) =>
    Duration(milliseconds: (seconds * 1000).toInt());
