import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/user/set_is_using_screen_reader.dart';

import '../../../utils/dependency_locator.dart';

void main() {
  for (final isUsingScreenReader in [true, false]) {
    test('stores that a screen reader is used: $isUsingScreenReader', () async {
      final storage = await registerInMemoryStorage(
        values: {'is_using_screen_reader': !isUsingScreenReader},
      );

      final result = await SetIsUsingScreenReader()(isUsingScreenReader);

      expect(result, isUsingScreenReader);
      expect(storage.isUsingScreenReader, isUsingScreenReader);
    });
  }
}
