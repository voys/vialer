import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/brand.dart';

import '../../../test_factory.dart';

String _select(Brand brand) => brand.select(
  vialer: 'vialer',
  voys: 'voys',
  verbonden: 'verbonden',
  annabel: 'annabel',
);

void main() {
  group('identifier getters', () {
    test('each identifier matches exactly one getter', () {
      final cases = <String, bool Function(Brand)>{
        'vialer': (b) => b.isVialer,
        'vialerStaging': (b) => b.isVialerStaging,
        'voys': (b) => b.isVoys,
        'verbonden': (b) => b.isVerbonden,
        'annabel': (b) => b.isAnnabel,
      };

      for (final identifier in cases.keys) {
        final brand = TestFactory.brand(identifier: identifier);

        for (final MapEntry(key: other, value: getter) in cases.entries) {
          expect(
            getter(brand),
            other == identifier,
            reason: '$other getter for $identifier',
          );
        }
      }
    });

    test('identifiers are case sensitive', () {
      expect(TestFactory.brand(identifier: 'Vialer').isVialer, isFalse);
    });
  });

  group('select', () {
    test('picks the value for each brand', () {
      expect(_select(TestFactory.brand()), 'vialer');
      expect(_select(TestFactory.brand(identifier: 'voys')), 'voys');
      expect(_select(TestFactory.brand(identifier: 'verbonden')), 'verbonden');
      expect(_select(TestFactory.brand(identifier: 'annabel')), 'annabel');
    });

    test('picks the vialer value for vialer staging', () {
      expect(_select(TestFactory.brand(identifier: 'vialerStaging')), 'vialer');
    });

    test('throws for an unknown brand', () {
      expect(
        () => _select(TestFactory.brand(identifier: '')),
        throwsUnsupportedError,
      );
    });
  });

  group('hasSupportUrl', () {
    test('is true with a support url', () {
      expect(
        TestFactory.brand(supportUrl: TestFactory.url()).hasSupportUrl,
        isTrue,
      );
    });

    test('is false without a support url', () {
      expect(TestFactory.brand().hasSupportUrl, isFalse);
    });
  });

  test('round trips through JSON', () {
    final brand = TestFactory.brand(
      signUpUrl: TestFactory.url(),
      supportUrl: TestFactory.url(),
      supportUrlNL: TestFactory.url(),
    );

    expect(Brand.fromJson(brand.toJson()), brand);
  });
}
