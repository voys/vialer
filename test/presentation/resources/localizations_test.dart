import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/messages.i18n.dart';
import 'package:vialer/presentation/resources/messages_de.i18n.dart';
import 'package:vialer/presentation/resources/messages_es.i18n.dart';
import 'package:vialer/presentation/resources/messages_fr.i18n.dart';
import 'package:vialer/presentation/resources/messages_nl.i18n.dart';
import 'package:vialer/presentation/resources/messages_pt.i18n.dart';

import '../../utils/widget_test_wrapper.dart';

void main() {
  const delegate = VialerLocalizations.delegate;

  group('delegate', () {
    for (final languageCode in VialerLocalizations.locales) {
      test('supports $languageCode', () {
        expect(delegate.isSupported(Locale(languageCode)), isTrue);
      });
    }

    test('supports a supported language in any country', () {
      expect(delegate.isSupported(const Locale('nl', 'BE')), isTrue);
    });

    test('does not support other languages', () {
      expect(delegate.isSupported(const Locale('it')), isFalse);
    });

    test('loads the localizations for the locale', () async {
      final localizations = await delegate.load(const Locale('de'));

      expect(localizations.locale, const Locale('de'));
      expect(localizations.msg, isA<MessagesDe>());
    });

    test('never reloads', () {
      expect(delegate.shouldReload(delegate), isFalse);
    });
  });

  group('messages', () {
    final expected = <String, Type>{
      'en': Messages,
      'nl': MessagesNl,
      'de': MessagesDe,
      'fr': MessagesFr,
      'es': MessagesEs,
      'pt': MessagesPt,
    };

    for (final MapEntry(key: languageCode, value: type) in expected.entries) {
      test('are $type for $languageCode', () {
        expect(
          VialerLocalizations(Locale(languageCode)).msg.runtimeType,
          type,
        );
      });
    }

    test('every supported language has messages', () {
      expect(expected.keys, unorderedEquals(VialerLocalizations.locales));
    });

    test('throw for an unsupported language', () {
      expect(
        () => VialerLocalizations(const Locale('it')),
        throwsUnsupportedError,
      );
    });

    test('are translated for each language', () {
      final translations = {
        for (final languageCode in VialerLocalizations.locales)
          VialerLocalizations(
            Locale(languageCode),
          ).msg.main.outgoingCLI.prompt.title,
      };

      expect(translations, hasLength(VialerLocalizations.locales.length));
    });
  });

  group('context', () {
    final checks = <String, bool Function(BuildContext)>{
      'en': (context) => context.isEnglish,
      'nl': (context) => context.isDutch,
      'de': (context) => context.isGerman,
      'fr': (context) => context.isFrench,
      'es': (context) => context.isSpanish,
      'pt': (context) => context.isPortuguese,
    };

    for (final languageCode in checks.keys) {
      testWidgets('knows when the language is $languageCode', (tester) async {
        final context = await tester.pumpLocalizedWidget(
          const SizedBox(),
          locale: Locale(languageCode),
        );

        for (final MapEntry(key: code, value: check) in checks.entries) {
          expect(check(context), code == languageCode, reason: code);
        }
      });
    }

    testWidgets('gives the messages of the current locale', (tester) async {
      final context = await tester.pumpLocalizedWidget(
        const SizedBox(),
        locale: const Locale('nl'),
      );

      expect(context.msg, isA<MessagesNl>());
    });
  });
}
