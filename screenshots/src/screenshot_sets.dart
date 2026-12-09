import 'package:device_frame/device_frame.dart';
import 'package:flutter/widgets.dart';

/// One store's image size, filled by the app running on [device].
class ScreenshotSet {
  const ScreenshotSet({
    required this.name,
    required this.device,
    required this.size,
    required this.pixelRatio,
    this.framed = true,
  });

  /// Also the folder its images are written to.
  final String name;
  final DeviceInfo device;

  /// The canvas in logical pixels, [pixelRatio] times smaller than the image.
  final Size size;
  final double pixelRatio;

  /// Without a frame the screen fills the canvas, so [size] must then be the
  /// device's screen size.
  final bool framed;

  TargetPlatform get platform => device.identifier.platform;
}

/// The App Store only takes these exact sizes, at 1320 x 2868 and 1284 x 2778
/// pixels.
final _appStore69 = Devices.ios.iPhone16ProMax;
final _appStore65 = Devices.ios.iPhone13ProMax;

/// Google Play rejects images more than twice as long as they are wide, which
/// every recent phone is, so the Android screen is a 1080 x 1920 one.
final _playStorePhone = DeviceInfo.genericPhone(
  platform: TargetPlatform.android,
  id: 'play-store-phone',
  name: 'Play Store phone',
  screenSize: const Size(432, 768),
  pixelRatio: 2.5,
  safeAreas: const EdgeInsets.only(top: 24),
);

final screenshotSets = [
  ScreenshotSet(
    name: 'app_store_iphone_6.9in',
    device: _appStore69,
    size: _appStore69.screenSize,
    pixelRatio: _appStore69.pixelRatio,
  ),
  ScreenshotSet(
    name: 'app_store_iphone_6.5in',
    device: _appStore65,
    size: _appStore65.screenSize,
    pixelRatio: _appStore65.pixelRatio,
  ),
  ScreenshotSet(
    name: 'play_store_phone',
    device: Devices.android.samsungGalaxyS25,
    size: _playStorePhone.screenSize,
    pixelRatio: _playStorePhone.pixelRatio,
  ),
  ScreenshotSet(
    name: 'raw_iphone_6.9in',
    device: _appStore69,
    size: _appStore69.screenSize,
    pixelRatio: _appStore69.pixelRatio,
    framed: false,
  ),
  ScreenshotSet(
    name: 'raw_iphone_6.5in',
    device: _appStore65,
    size: _appStore65.screenSize,
    pixelRatio: _appStore65.pixelRatio,
    framed: false,
  ),
  ScreenshotSet(
    name: 'raw_android_phone',
    device: _playStorePhone,
    size: _playStorePhone.screenSize,
    pixelRatio: _playStorePhone.pixelRatio,
    framed: false,
  ),
];
