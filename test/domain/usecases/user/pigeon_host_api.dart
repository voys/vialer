import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers calls to the native pigeon host api [method] (for example
/// `MiddlewareRegistrar.unregister`) with [reply], and returns the arguments of
/// every call made. Only supports arguments of standard types.
List<List<Object?>> mockPigeonHostApi(String method, {Object? reply}) {
  const codec = StandardMessageCodec();
  final channel = 'dev.flutter.pigeon.vialer.$method';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <List<Object?>>[];

  messenger.setMockMessageHandler(channel, (message) async {
    calls.add((codec.decodeMessage(message) as List<Object?>?) ?? const []);
    return codec.encodeMessage(<Object?>[reply]);
  });
  addTearDown(() => messenger.setMockMessageHandler(channel, null));

  return calls;
}
