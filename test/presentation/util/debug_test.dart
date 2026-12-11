import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/util/debug.dart';

void main() {
  test('tests run in debug mode', () {
    expect(inDebugMode, isTrue);
  });

  test('doIfNotDebug skips the callback in debug mode', () async {
    var called = false;

    await doIfNotDebug(() => called = true);

    expect(called, isFalse);
  });
}
