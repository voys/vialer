import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/repositories/clipboard/clipboard_repository.dart';
import 'package:vialer/presentation/util/pigeon.dart';

import '../../../test_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('getClipboardText', () {
    void mockClipboard(Map<String, dynamic>? data) => messenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          return call.method == 'Clipboard.getData' ? data : null;
        });

    tearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    test('returns the text on the clipboard', () async {
      mockClipboard({'text': TestFactory.mobileNumber});

      expect(
        await ClipboardRepository().getClipboardText(),
        TestFactory.mobileNumber,
      );
    });

    test('is null for an empty clipboard', () async {
      mockClipboard(null);

      expect(await ClipboardRepository().getClipboardText(), isNull);
    });
  });

  group('hasPhoneNumberInClipboard', () {
    const channel = 'dev.flutter.pigeon.vialer.NativeClipboard.hasPhoneNumber';

    tearDown(() => messenger.setMockMessageHandler(channel, null));

    for (final hasNumber in [true, false]) {
      test('returns $hasNumber from the native side', () async {
        messenger.setMockMessageHandler(
          channel,
          (_) async =>
              NativeClipboard.pigeonChannelCodec.encodeMessage([hasNumber]),
        );

        expect(
          await ClipboardRepository().hasPhoneNumberInClipboard(),
          hasNumber,
        );
      });
    }
  });
}
