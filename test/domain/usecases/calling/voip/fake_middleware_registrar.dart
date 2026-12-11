import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers the native middleware registrar's channels and records what the
/// app asked it to do.
class FakeMiddlewareRegistrar {
  FakeMiddlewareRegistrar() {
    TestWidgetsFlutterBinding.ensureInitialized();
    _handle('register', (argument) => registered.add(argument! as String));
    _handle('unregister', (argument) => unregistered.add(argument! as int));
  }

  static const _codec = StandardMessageCodec();

  final registered = <String>[];
  final unregistered = <int>[];

  void _handle(String method, void Function(Object? argument) record) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler(
            'dev.flutter.pigeon.vialer.MiddlewareRegistrar.$method',
            (message) async {
              record((_codec.decodeMessage(message)! as List<Object?>).single);
              return _codec.encodeMessage(<Object?>[]);
            },
          );
}
