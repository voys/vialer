import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/dependency_locator.dart';

/// Registers global behaviour for every test, see
/// [flutter_test](https://pub.dev/packages/flutter_test#running-tests).
Future<void> testExecutable(FutureOr<void> Function() test) async {
  setUp(() {
    // Keeps test output readable.
    Logger.root.level = Level.OFF;

    // Tests register their own mocks, often replacing those of setUp.
    dependencyLocator.allowReassignment = true;
  });

  // Reset everything after each test so test order never matters.
  tearDown(() async {
    resetMockitoState();
    await dependencyLocator.reset();
  });

  await test();
}
