/// What `flutter test` lacks to render the app as a device would: its fonts
/// and the platform plugins it talks to.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// `flutter test` starts with asset fonts disabled and draws every glyph as a
/// box, so this registers the fonts a device would use.
///
/// The iOS sets need San Francisco, which only macOS ships, so the export runs
/// on a Mac. The Android sets use the Roboto that comes with the Flutter SDK.
Future<void> loadHeadlessFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;

  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }

  final materialFonts =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  await _load('Roboto', [
    for (final weight in const ['Light', 'Regular', 'Medium', 'Bold'])
      '$materialFonts/Roboto-$weight.ttf',
  ]);

  // A variable font, the engine picks each weight from its axis. These are the
  // families Flutter's iOS typography asks for.
  const sanFrancisco = '/System/Library/Fonts/SFNS.ttf';
  await _load('CupertinoSystemText', [sanFrancisco]);
  await _load('CupertinoSystemDisplay', [sanFrancisco]);
}

Future<void> _load(String family, List<String> paths) async {
  final loader = FontLoader(family);

  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) {
      throw StateError(
        'No font at $path. The iOS sets need macOS for San Francisco, and '
        'FLUTTER_ROOT must point at the SDK running this export.',
      );
    }
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }

  await loader.load();
}

/// Names the platform's font on all text that names none, such as a `RichText`
/// without a style. A device draws that in its system font, but `flutter test`
/// in boxes.
class ScreenshotBinding extends AutomatedTestWidgetsFlutterBinding {
  /// Before the layout, as boxes are wide enough to make a row overflow.
  @override
  void drawFrame() {
    buildOwner!.buildScope(rootElement!);
    useSystemFontWhereNoneIsNamed();
    super.drawFrame();
  }

  void useSystemFontWhereNoneIsNamed() {
    final style = TextStyle(
      fontFamily: defaultTargetPlatform == TargetPlatform.iOS
          ? 'CupertinoSystemText'
          : 'Roboto',
    );

    void visit(RenderObject object) {
      if (object is RenderParagraph && object.text.style?.fontFamily == null) {
        object.text = TextSpan(style: style, children: [object.text]);
      } else if (object is RenderEditable) {
        final text = object.text;
        if (text != null && text.style?.fontFamily == null) {
          object.text = TextSpan(style: style, children: [text]);
        }
      }
      object.visitChildren(visit);
    }

    renderViews.forEach(visit);
  }
}

/// Plugins the app calls while starting that have no implementation under
/// `flutter test`. Each answers as an empty result would.
void mockPlatformChannels() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  for (final channel in const [
    'com.bottlepay/flutter_libphonenumber',
    'flutter_keyboard_visibility',
  ]) {
    messenger.setMockMethodCallHandler(
      MethodChannel(channel),
      (_) async => null,
    );
  }

  // The device's language, country and localized country names, for the
  // country the mobile number field starts on.
  messenger.setMockMethodCallHandler(
    const MethodChannel('country_codes'),
    (_) async => ['nl', 'NL', <String, String>{}],
  );
}
