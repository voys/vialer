import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers url_launcher's platform channel, returning the arguments of every
/// url that was launched.
List<Map<Object?, Object?>> mockUrlLauncher() {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final launched = <Map<Object?, Object?>>[];

  messenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method != 'launch') return true;
    launched.add(call.arguments as Map<Object?, Object?>);
    return true;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

  return launched;
}
