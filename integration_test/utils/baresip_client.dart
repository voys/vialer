import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'test_log.dart';

/// Remote control for the local [baresip](https://github.com/baresip/baresip)
/// SIP client, which acts as the remote party in calling tests so the app can
/// receive a real incoming call.
///
/// baresip is configured and started by `./utils/bin/run-integration-tests`,
/// which also makes [_host]:[_port] on the device reach the baresip running on
/// the host machine: through `adb reverse` on a local device, through the
/// egress tunnel on emulator.wtf.
///
/// Commands go over baresip's `ctrl_tcp` module, which speaks
/// [netstrings](https://cr.yp.to/proto/netstrings.txt) wrapping a JSON payload:
/// `<byte length of the json>:<json>,`.
class BaresipClient {
  BaresipClient._(this._socket, this._subscription, this._messages);

  static const _host = String.fromEnvironment(
    'INTEGRATION_TEST_BARESIP_HOST',
    defaultValue: '127.0.0.1',
  );
  static const _port = 4444;
  static const _connectTimeout = Duration(seconds: 5);

  final Socket _socket;
  final StreamSubscription<Uint8List> _subscription;
  final List<Map<String, dynamic>> _messages;

  /// Only used to give every command a distinguishable token, which baresip
  /// echoes back in its response so the log can be correlated.
  int _commandCount = 0;

  static Future<BaresipClient> connect() async {
    // ignore: close_sinks
    final Socket socket;
    try {
      socket = await Socket.connect(_host, _port, timeout: _connectTimeout);
    } on SocketException catch (e, stackTrace) {
      Error.throwWithStackTrace(
        TestFailure(
          'Could not reach baresip on $_host:$_port ($e). It is started by '
          './utils/bin/run-integration-tests, so check ~/.baresip/baresip.log '
          'to see whether it came up and registered. A local Android device '
          'reaches the host through `adb reverse tcp:$_port tcp:$_port`, '
          'emulator.wtf through its egress tunnel; the same script sets up '
          'both.',
        ),
        stackTrace,
      );
    }

    final pending = <int>[];
    final messages = <Map<String, dynamic>>[];

    // ignore: cancel_subscriptions
    final subscription = socket.listen(
      (data) {
        pending.addAll(data);
        for (final message in _takeMessages(pending)) {
          messages.add(message);
          _log(message);
        }
      },
      onError: (Object e) => TestLog.warning('baresip socket error: $e'),
    );

    return BaresipClient._(socket, subscription, messages);
  }

  /// Whether baresip has reported that a call ended, which it broadcasts as a
  /// `CALL_CLOSED` event to every connected ctrl_tcp client.
  bool get hasSeenCallClosed => _messages.any(
    (event) => event['type'] == 'CALL_CLOSED',
  );

  /// Why baresip's call ended, such as `480 Temporarily Unavailable`, or null
  /// while it hasn't.
  String? get callClosedReason => _messages
      .where((event) => event['type'] == 'CALL_CLOSED')
      .map((event) => '${event['param'] ?? 'no reason given'}')
      .firstOrNull;

  /// The DTMF digits baresip received from the app, in order.
  String get receivedDtmf => _messages
      .where((event) => event['type'] == 'CALL_DTMF_START')
      .map((event) => event['param'])
      .join();

  /// Removes every complete netstring from [pending] and decodes its payload.
  ///
  /// Works on bytes rather than a decoded string because the netstring length
  /// counts bytes, and a packet can end halfway through a multi-byte
  /// character, such as in a display name.
  static List<Map<String, dynamic>> _takeMessages(List<int> pending) {
    final messages = <Map<String, dynamic>>[];
    while (true) {
      final separator = pending.indexOf(_colon);
      if (separator == -1) break;

      final length = int.tryParse(
        String.fromCharCodes(pending.sublist(0, separator)),
      );
      final end = separator + 1 + (length ?? 0);
      // Wait until the trailing comma that closes the netstring has arrived.
      if (length == null || end >= pending.length) break;

      final payload = utf8.decode(pending.sublist(separator + 1, end));
      pending.removeRange(0, end + 1);

      final message = jsonDecode(payload);
      if (message is Map<String, dynamic>) messages.add(message);
    }
    return messages;
  }

  static final _colon = ':'.codeUnitAt(0);

  /// Events say what happened to the call, responses whether a command
  /// worked.
  static void _log(Map<String, dynamic> message) {
    if (message['event'] == true) {
      final param = message['param'];
      TestLog.step(
        '🛰️',
        'baresip: ${message['type']}'
            '${param is String && param.isNotEmpty ? ' ($param)' : ''}',
      );
    } else if (message['response'] == true && message['ok'] != true) {
      TestLog.warning('baresip refused a command: ${message['data']}');
    }
  }

  Future<void> dial(String number) => _send('dial', number);

  Future<void> hangup() => _send('hangup');

  /// Hangs up every call baresip has, such as after a transfer left it with
  /// a call to someone other than the app.
  Future<void> hangupAll() => _send('hangupall');

  Future<void> close() async {
    await _subscription.cancel();
    await _socket.flush();
    await _socket.close();
    _socket.destroy();
  }

  Future<void> _send(String command, [String params = '']) async {
    final payload = jsonEncode({
      'command': command,
      'params': params,
      'token': 'integration-test-${_commandCount++}',
    });

    TestLog.step(
      '🛰️',
      'Telling baresip to $command${params.isEmpty ? '' : ' $params'}',
    );
    _socket.write('${utf8.encode(payload).length}:$payload,');
    await _socket.flush();
  }
}
