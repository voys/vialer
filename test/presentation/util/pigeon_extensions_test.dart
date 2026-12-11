import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/util/pigeon.dart';
import 'package:vialer/presentation/util/pigeon_extensions.dart';

import '../../test_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('passes the number from native to the callback', () async {
    final numbers = <String>[];
    NativeToFlutterSetup.onLaunchDialerAndPopulateNumber(numbers.add);
    addTearDown(() => NativeToFlutter.setUp(null));

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'dev.flutter.pigeon.vialer.NativeToFlutter.'
          'launchDialerAndPopulateNumber',
          NativeToFlutter.pigeonChannelCodec.encodeMessage([
            TestFactory.mobileNumber,
          ]),
          (_) {},
        );

    expect(numbers, [TestFactory.mobileNumber]);
  });

  test('replies with an error when the callback throws', () async {
    NativeToFlutterSetup.onLaunchDialerAndPopulateNumber(
      (_) => throw StateError('Dialer unavailable'),
    );
    addTearDown(() => NativeToFlutter.setUp(null));

    ByteData? reply;
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'dev.flutter.pigeon.vialer.NativeToFlutter.'
          'launchDialerAndPopulateNumber',
          NativeToFlutter.pigeonChannelCodec.encodeMessage([
            TestFactory.mobileNumber,
          ]),
          (data) => reply = data,
        );

    final decoded =
        NativeToFlutter.pigeonChannelCodec.decodeMessage(reply)! as List;
    expect(decoded.first, 'error');
  });
}
