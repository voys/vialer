import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:vialer/domain/usecases/call_records/client/purge_local_call_records.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory documents;
  late File legacyFile;

  setUp(() {
    documents = Directory.systemTemp.createTempSync('documents');
    legacyFile = File(p.join(documents.path, 'db.sqlite'));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'getApplicationDocumentsDirectory'
              ? documents.path
              : null,
        );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    documents.deleteSync(recursive: true);
  });

  test('deletes the legacy call records database', () async {
    legacyFile.writeAsStringSync('records');

    await RemoveLegacyClientCallRecordsFile()();

    expect(legacyFile.existsSync(), isFalse);
  });

  test('leaves other files alone', () async {
    final other = File(p.join(documents.path, 'contacts.json'))
      ..writeAsStringSync('[]');

    await RemoveLegacyClientCallRecordsFile()();

    expect(other.existsSync(), isTrue);
  });

  test('does nothing when the database was already removed', () async {
    await expectLater(RemoveLegacyClientCallRecordsFile()(), completes);
  });
}
