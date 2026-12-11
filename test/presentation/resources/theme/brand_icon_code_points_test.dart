import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/resources/theme/brand_icon_code_points.dart';
import 'package:vialer/presentation/resources/theme/brand_theme.dart';

import '../../../test_factory.dart';

void main() {
  const expected = {
    'vialer': BrandIconCodePoints.vialer,
    'vialerStaging': BrandIconCodePoints.vialer,
    'voys': BrandIconCodePoints.voys,
    'verbonden': BrandIconCodePoints.verbonden,
    'annabel': BrandIconCodePoints.annabel,
  };

  for (final MapEntry(key: identifier, value: codePoint) in expected.entries) {
    test('$identifier uses its own icon', () {
      final brand = TestFactory.brand(identifier: identifier);

      expect(brand.iconCodePoint, codePoint);
      expect(brand.icon.codePoint, codePoint);
      expect(brand.icon.fontFamily, 'BrandIcons');
    });
  }

  test('every brand has a different icon', () {
    expect(
      {
        BrandIconCodePoints.vialer,
        BrandIconCodePoints.voys,
        BrandIconCodePoints.verbonden,
        BrandIconCodePoints.annabel,
      },
      hasLength(4),
    );
  });

  test('throws for an unknown brand', () {
    expect(
      () => TestFactory.brand(identifier: 'unknown').iconCodePoint,
      throwsUnsupportedError,
    );
  });
}
