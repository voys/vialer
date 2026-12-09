import 'dart:io';
import 'dart:ui' as ui;

import 'package:device_frame/device_frame.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart';
import 'package:vialer/domain/usecases/user/get_brand.dart';
import 'package:vialer/presentation/features/recent/widgets/item.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/brand_provider/widget.dart';

import 'screens.dart';
import 'src/demo_dependencies.dart';
import 'src/headless.dart';
import 'src/screenshot_sets.dart';

/// Writes every screenshot of the brand and platform it is built for, in
/// every language, to `screenshots/output/<brand>/<language>/<set>/`.
///
/// Run it through `utils/bin/screenshots`, which builds each brand for each
/// platform in turn. The platform needs a run of its own, because the app
/// builds its theme once for the platform it starts on.
void main() {
  final platform = switch (const String.fromEnvironment('PLATFORM')) {
    'ios' => TargetPlatform.iOS,
    'android' => TargetPlatform.android,
    _ => throw ArgumentError(
      'Pass --dart-define=PLATFORM=ios or --dart-define=PLATFORM=android',
    ),
  };
  final sets = _only(
    const String.fromEnvironment('SETS'),
    screenshotSets.where((set) => set.platform == platform),
    by: (set) => set.name,
  );
  final languages = _only(
    const String.fromEnvironment('LANGUAGES'),
    VialerLocalizations.locales,
  );

  setUpAll(() async {
    initializeTimeZones();
    // One European date format in every language, as the device's locale is
    // always en_US here.
    await initializeDateFormatting('en_GB');
    // ignore: invalid_use_of_visible_for_testing_member
    debugRecentCallHeaderLocaleName = 'en_GB';
    await loadHeadlessFonts();
    await setUpDemoDependencies();
  });

  testWidgets('export', (tester) async {
    final output = 'screenshots/output/${GetBrand()().identifier}';

    // flutter test draws shadows as hard-edged blocks so goldens match across
    // machines. The binding checks these are reset when the test ends.
    debugDisableShadows = false;
    debugDefaultTargetPlatformOverride = platform;
    try {
      for (final set in sets) {
        await tester.binding.setSurfaceSize(set.size);

        for (final language in languages) {
          // Only clear this set in this language, so rendering one keeps the
          // others.
          final folder = Directory('$output/$language/${set.name}');
          if (folder.existsSync()) folder.deleteSync(recursive: true);

          for (final (index, screenshot) in screenshots.indexed) {
            final image = await _capture(
              tester,
              set,
              screenshot,
              Locale(language),
            );
            await _write(
              tester,
              image,
              into: File(
                '${folder.path}/'
                '${'${index + 1}'.padLeft(2, '0')}_${screenshot.name}.png',
              ),
            );
            image.dispose();
          }
        }
      }
    } finally {
      debugDisableShadows = true;
      debugDefaultTargetPlatformOverride = null;
      await tester.binding.setSurfaceSize(null);
    }
  });
}

/// [all], or only those in [wanted], a comma separated list of names.
Iterable<T> _only<T>(
  String wanted,
  Iterable<T> all, {
  String Function(T)? by,
}) {
  if (wanted.isEmpty) return all;

  final names = wanted.split(',');
  return all.where((item) => names.contains(by?.call(item) ?? '$item'));
}

Future<ui.Image> _capture(
  WidgetTester tester,
  ScreenshotSet set,
  Screenshot screenshot,
  Locale locale,
) async {
  final key = GlobalKey();

  // A new key per image, so nothing of the previous screen is reused.
  await tester.pumpWidget(
    _Canvas(
      key: UniqueKey(),
      set: set,
      boundaryKey: key,
      app: screenshot.build(locale),
    ),
  );
  await tester.pumpAndSettle();

  if (screenshot.then != null) {
    await screenshot.then!(tester);
    // Past the delays some taps start, such as the screen reader's
    // announcements, which would otherwise still be pending when the test ends.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;

  // toImage completes on the engine, which the test's fake clock never
  // reaches unless it runs outside it.
  return (await tester.runAsync(
    () => boundary.toImage(pixelRatio: set.pixelRatio),
  ))!;
}

Future<void> _write(
  WidgetTester tester,
  ui.Image image, {
  required File into,
}) async {
  await tester.runAsync(() async {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);

    into
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });

  // ignore: avoid_print
  print('wrote ${into.path}');
}

/// The image: [app] on [set]'s device, framed on the brand's colour or filling
/// the canvas.
class _Canvas extends StatelessWidget {
  const _Canvas({
    required this.set,
    required this.boundaryKey,
    required this.app,
    super.key,
  });

  final ScreenshotSet set;
  final GlobalKey boundaryKey;
  final Widget app;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: boundaryKey,
    child: MediaQuery(
      data: MediaQueryData(size: set.size, devicePixelRatio: set.pixelRatio),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: BrandProvider(
          child: Builder(
            builder: (context) => set.framed
                ? ColoredBox(
                    color: context.brand.theme.colors.primary,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: DeviceFrame(device: set.device, screen: app),
                    ),
                  )
                : MediaQuery(
                    data: DeviceFrame.mediaQuery(
                      context: context,
                      info: set.device,
                      orientation: Orientation.portrait,
                    ),
                    child: app,
                  ),
          ),
        ),
      ),
    ),
  );
}
