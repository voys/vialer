import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/util/json_converter.dart';

void main() {
  const converter = JsonIdConverter();

  group('fromJson', () {
    test('parses a numeric string', () {
      expect(converter.fromJson('123'), 123);
    });

    test('returns null for null', () {
      expect(converter.fromJson(null), isNull);
    });

    test('throws for a non-numeric string', () {
      expect(() => converter.fromJson('abc'), throwsFormatException);
    });

    test('throws for an empty string', () {
      expect(() => converter.fromJson(''), throwsFormatException);
    });
  });

  group('toJson', () {
    test('converts an id to a string', () {
      expect(converter.toJson(123), '123');
    });

    test('returns null for null', () {
      expect(converter.toJson(null), isNull);
    });
  });

  test('round trips an id', () {
    expect(converter.fromJson(converter.toJson(42)), 42);
  });
}
