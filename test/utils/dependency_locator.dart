import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/secure_storage/secure_storage_repository.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';

import '../mocks.dart';

/// Registers [instance] as the [T] that `dependencyLocator<T>()` returns.
///
/// Always pass [T] explicitly, otherwise a mock is registered under its own
/// type: `registerMock<StorageRepository>(MockStorageRepository())`.
T registerMock<T extends Object>(T instance) {
  assert(
    !'$T'.startsWith('Mock'),
    'Pass the mocked type explicitly to registerMock.',
  );
  dependencyLocator.registerSingleton<T>(instance);
  return instance;
}

/// Registers a real [StorageRepository] and [SettingsRepository] backed by
/// in-memory [SharedPreferences], for tests that care about what was stored
/// rather than how. Pass [user] to start out logged in.
Future<StorageRepository> registerInMemoryStorage({
  Map<String, Object> values = const {},
  User? user,
}) async {
  SharedPreferences.setMockInitialValues(values);
  final preferences = await SharedPreferences.getInstance();
  dependencyLocator
    ..registerSingleton<SharedPreferences>(preferences)
    ..registerSingleton<SettingsRepository>(SettingsRepository(preferences));
  final storage = registerMock<StorageRepository>(
    StorageRepository(
      preferences,
      SecureStorageRepository(MockSharedSecureStorage()),
    ),
  );
  if (user != null) storage.user = user;
  return storage;
}

/// Registers a real [EventBus] and its [EventBusObserver], returning the bus
/// so tests can broadcast or listen to events.
EventBus registerEventBus() {
  final eventBus = StreamController<EventBusEvent>.broadcast();
  dependencyLocator
    ..registerSingleton<EventBus>(eventBus)
    ..registerSingleton<EventBusObserver>(eventBus.stream);
  return eventBus;
}
