import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/util/nullable_copy_with_argument.dart';

void main() {
  group('valueOrNull', () {
    test('keeps the unmodified value when no argument is given', () {
      const NullableCopyWithArgument<String> argument = null;

      expect(argument.valueOrNull(unmodified: 'old'), 'old');
    });

    test('uses the value returned by the argument', () {
      String? argument() => 'new';

      expect(argument.valueOrNull(unmodified: 'old'), 'new');
    });

    test('sets the value to null when the argument returns null', () {
      String? argument() => null;

      expect(argument.valueOrNull(unmodified: 'old'), isNull);
    });
  });

  group('valueOrFallback', () {
    test('keeps the unmodified value when no argument is given', () {
      const NullableCopyWithArgument<List<int>> argument = null;

      expect(argument.valueOrFallback(unmodified: [1], fallback: []), [1]);
    });

    test('uses the fallback when the unmodified value is null', () {
      const NullableCopyWithArgument<List<int>> argument = null;

      expect(argument.valueOrFallback(unmodified: null, fallback: []), []);
    });

    test('uses the value returned by the argument', () {
      List<int>? argument() => [2];

      expect(argument.valueOrFallback(unmodified: [1], fallback: []), [2]);
    });

    test('uses the fallback when the argument returns null', () {
      List<int>? argument() => null;

      expect(argument.valueOrFallback(unmodified: [1], fallback: []), []);
    });
  });
}
