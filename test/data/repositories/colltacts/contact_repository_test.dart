import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/presentation/util/pigeon.dart';

import '../../../test_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const importContacts = 'dev.flutter.pigeon.vialer.Contacts.importContacts';
  const importAvatars =
      'dev.flutter.pigeon.vialer.Contacts.importContactAvatars';

  late Directory documents;
  late List<Contact> nativeContacts;
  late int imports;
  late Completer<void> avatarImportStarted;
  Completer<void>? slowImport;

  File cacheFile() => File('${documents.path}/contacts_cache.json');

  // getContacts keeps importing in the background after returning cached
  // contacts. Let that finish before tearDown removes the channel mocks it
  // uses, otherwise it fails whichever test runs next.
  Future<void> backgroundImportFinished() async {
    await avatarImportStarted.future;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  setUp(() {
    documents = Directory.systemTemp.createTempSync('contacts');
    nativeContacts = [];
    imports = 0;
    avatarImportStarted = Completer();
    slowImport = null;

    messenger
      ..setMockMethodCallHandler(pathProvider, (_) async => documents.path)
      ..setMockMessageHandler(importContacts, (message) async {
        imports++;
        await slowImport?.future;
        final arguments =
            Contacts.pigeonChannelCodec.decodeMessage(message)! as List;
        File(arguments.single! as String).writeAsStringSync(
          jsonEncode(nativeContacts),
        );
        return Contacts.pigeonChannelCodec.encodeMessage(<Object?>[]);
      })
      ..setMockMessageHandler(importAvatars, (_) async {
        if (!avatarImportStarted.isCompleted) avatarImportStarted.complete();
        return Contacts.pigeonChannelCodec.encodeMessage(<Object?>[]);
      });
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(pathProvider, null)
      ..setMockMessageHandler(importContacts, null)
      ..setMockMessageHandler(importAvatars, null);
    if (documents.existsSync()) documents.deleteSync(recursive: true);
  });

  group('getContacts', () {
    test('imports the native contacts with their avatar paths', () async {
      final contact = TestFactory.contact(identifier: '42');
      nativeContacts = [contact];

      final contacts = await ContactRepository().getContacts(latest: true);

      expect(contacts, [
        contact.copyWith(avatarPath: '${documents.path}/avatar_cache/42.jpg'),
      ]);
    });

    test('leaves out contacts without an identifier', () async {
      nativeContacts = [
        TestFactory.contact(identifier: '1'),
        TestFactory.contact().copyWith(identifier: null),
        TestFactory.contact(identifier: ' '),
      ];

      final contacts = await ContactRepository().getContacts(latest: true);

      expect(contacts.map((c) => c.identifier), ['1']);
    });

    test('returns contacts cached in memory', () async {
      final repository = ContactRepository();
      nativeContacts = [TestFactory.contact(identifier: '1')];
      await repository.getContacts(latest: true);
      nativeContacts = [];

      final contacts = await repository.getContacts();
      avatarImportStarted = Completer();
      await backgroundImportFinished();

      expect(contacts.map((c) => c.identifier), ['1']);
    });

    test('returns contacts cached in a file from an earlier session', () async {
      cacheFile().writeAsStringSync(
        jsonEncode([TestFactory.contact(identifier: '7')]),
      );

      slowImport = Completer();

      final contacts = await ContactRepository().getContacts();
      slowImport!.complete();
      await backgroundImportFinished();

      expect(contacts.map((c) => c.identifier), ['7']);
    });

    test('waits for the import when nothing is cached', () async {
      nativeContacts = [TestFactory.contact(identifier: '1')];

      final contacts = await ContactRepository().getContacts();

      expect(contacts.map((c) => c.identifier), ['1']);
      expect(imports, 1);
    });

    test('is empty when there are no native contacts', () async {
      expect(await ContactRepository().getContacts(latest: true), isEmpty);
    });
  });

  group('cleanUp', () {
    test('deletes the cached files', () async {
      cacheFile().writeAsStringSync('[]');

      await ContactRepository().cleanUp();
      await pumpEventQueue();

      expect(cacheFile().existsSync(), isFalse);
      expect(
        Directory('${documents.path}/avatar_cache').existsSync(),
        isFalse,
      );
    });
  });
}
