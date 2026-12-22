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
/// every language and appearance, to
/// `screenshots/output/<brand>/<language>/<set>/`, and an overview of all the
/// bare screens to `screenshots/output/<brand>/collage_<brand>_<platform>.png`.
/// The dark ones go to `<set>_dark/` and `collage_<brand>_<platform>_dark.png`.
///
/// Run it through `utils/bin/screenshots`, which builds each brand for each
/// platform in turn. The platform needs a run of its own, because the app
/// builds its theme once for the platform it starts on.
void main() {
  ScreenshotBinding();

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
  final shots = [
    for (final screenshot in screenshots)
      if (screenshot.platform == null || screenshot.platform == platform)
        screenshot,
  ];
  final appearances = _only(
    const String.fromEnvironment('APPEARANCES'),
    Brightness.values,
    by: (brightness) => brightness.name,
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
    final brand = GetBrand()().identifier;
    final output = 'screenshots/output/$brand';

    // flutter test draws shadows as hard-edged blocks so goldens match across
    // machines. The binding checks these are reset when the test ends.
    debugDisableShadows = false;
    debugDefaultTargetPlatformOverride = platform;
    try {
      for (final brightness in appearances) {
        final suffix = brightness == Brightness.dark ? '_dark' : '';

        for (final set in sets) {
          await tester.binding.setSurfaceSize(set.size);

          for (final language in languages) {
            // Only clear this set in this language, so rendering one keeps
            // the others.
            final folder = Directory('$output/$language/${set.name}$suffix');
            if (folder.existsSync()) folder.deleteSync(recursive: true);

            for (final (index, screenshot) in shots.indexed) {
              final image = await _capture(
                tester,
                set,
                screenshot,
                Locale(language),
                brightness,
              );
              await _write(
                tester,
                image,
                into: _file(folder, index, screenshot),
              );
              image.dispose();
            }
          }
        }

        final raw = sets.where((set) => !set.framed).firstOrNull;
        if (raw != null) {
          await _writeCollage(
            tester,
            screenshots: shots,
            folder: Directory('$output/${languages.first}/${raw.name}$suffix'),
            cell: raw.size,
            brightness: brightness,
            title: [
              GetBrand()().appName,
              if (platform == TargetPlatform.iOS) 'iOS' else 'Android',
              if (brightness == Brightness.dark) 'Dark',
            ].join(' · '),
            into: File(
              // Named after the brand too, to tell them apart outside their
              // folder, such as among Codemagic's artefacts.
              '$output/collage_${brand}_'
              '${const String.fromEnvironment('PLATFORM')}$suffix.png',
            ),
          );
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

File _file(Directory folder, int index, Screenshot screenshot) => File(
  '${folder.path}/${'${index + 1}'.padLeft(2, '0')}_${screenshot.name}.png',
);

Future<ui.Image> _capture(
  WidgetTester tester,
  ScreenshotSet set,
  Screenshot screenshot,
  Locale locale,
  Brightness brightness,
) async {
  final key = GlobalKey();

  // Emptied first, as a widget with a global key, such as the onboarding,
  // would otherwise take its state along into the next image.
  await tester.pumpWidget(const SizedBox.shrink());

  // A new key per image, so nothing of the previous screen is reused.
  await tester.pumpWidget(
    _Canvas(
      key: UniqueKey(),
      set: set,
      brightness: brightness,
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

  // Lists build their items during the layout, which is too late for the frame
  // they first appear in.
  (tester.binding as ScreenshotBinding).useSystemFontWhereNoneIsNamed();
  await tester.pump();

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
    required this.brightness,
    required this.boundaryKey,
    required this.app,
    super.key,
  });

  final ScreenshotSet set;

  /// The device's appearance, which the app's theme follows.
  final Brightness brightness;

  final GlobalKey boundaryKey;
  final Widget app;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: boundaryKey,
    child: MediaQuery(
      data: MediaQueryData(
        size: set.size,
        devicePixelRatio: set.pixelRatio,
        platformBrightness: brightness,
      ),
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

const _collagePixelRatio = 1.5;
const _collageColumns = 7;
const _collageGap = 32.0;
const _collagePadding = 56.0;
const _collageLabelHeight = 44.0;
const _collageHeaderHeight = 96.0;

/// Every screenshot in [folder] side by side on one image, each the size of
/// [cell].
Future<void> _writeCollage(
  WidgetTester tester, {
  required List<Screenshot> screenshots,
  required Directory folder,
  required Size cell,
  required Brightness brightness,
  required String title,
  required File into,
}) async {
  // Scaled down as they are read, as the collage is drawn smaller than the
  // screenshots themselves.
  final images = (await tester.runAsync(
    () => Future.wait([
      for (final (index, screenshot) in screenshots.indexed)
        _read(
          _file(folder, index, screenshot),
          width: (cell.width * _collagePixelRatio).round(),
        ).then((image) => (screenshot.name, image)),
    ]),
  ))!;

  final rows = (images.length / _collageColumns).ceil();
  await tester.binding.setSurfaceSize(
    Size(
      _collagePadding * 2 +
          _collageColumns * cell.width +
          (_collageColumns - 1) * _collageGap,
      _collagePadding * 2 +
          _collageHeaderHeight +
          rows * (cell.height + _collageLabelHeight) +
          (rows - 1) * _collageGap,
    ),
  );

  final key = GlobalKey();
  await tester.pumpWidget(
    _Collage(
      boundaryKey: key,
      brightness: brightness,
      title: title,
      images: images,
      cell: cell,
    ),
  );
  await tester.pump();

  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final collage = (await tester.runAsync(
    () => boundary.toImage(pixelRatio: _collagePixelRatio),
  ))!;
  await _write(tester, collage, into: into);

  collage.dispose();
  for (final (_, image) in images) {
    image.dispose();
  }
}

Future<ui.Image> _read(File file, {required int width}) async {
  final codec = await ui.instantiateImageCodec(
    file.readAsBytesSync(),
    targetWidth: width,
  );
  return (await codec.getNextFrame()).image;
}

class _Collage extends StatelessWidget {
  const _Collage({
    required this.boundaryKey,
    required this.brightness,
    required this.title,
    required this.images,
    required this.cell,
  });

  final GlobalKey boundaryKey;

  /// Of the screens, which the background matches.
  final Brightness brightness;

  final String title;
  final List<(String, ui.Image)> images;
  final Size cell;

  @override
  Widget build(BuildContext context) {
    final font = defaultTargetPlatform == TargetPlatform.iOS
        ? 'CupertinoSystemText'
        : 'Roboto';
    final dark = brightness == Brightness.dark;

    return RepaintBoundary(
      key: boundaryKey,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: dark ? const Color(0xFF111113) : const Color(0xFFEDEDF0),
          child: Padding(
            padding: const EdgeInsets.all(_collagePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: _collageHeaderHeight,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: font,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: dark
                          ? const Color(0xFFD6D6DA)
                          : const Color(0xFF1C1C1E),
                    ),
                  ),
                ),
                Wrap(
                  spacing: _collageGap,
                  runSpacing: _collageGap,
                  children: [
                    for (final (name, image) in images)
                      SizedBox(
                        width: cell.width,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(28),
                              child: RawImage(
                                image: image,
                                width: cell.width,
                                height: cell.height,
                                fit: BoxFit.fill,
                              ),
                            ),
                            SizedBox(
                              height: _collageLabelHeight,
                              child: Center(
                                child: Text(
                                  name.replaceAll('_', ' '),
                                  style: TextStyle(
                                    fontFamily: font,
                                    fontSize: 22,
                                    color: dark
                                        ? const Color(0xFF9A9AA0)
                                        : const Color(0xFF5A5A60),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
