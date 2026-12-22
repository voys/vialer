import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/colltacts/contact_populator.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/call_records/client/client_calls.dart';
import 'package:vialer/data/repositories/call_records/personal/recent_call_repository.dart';
import 'package:vialer/data/repositories/clipboard/clipboard_repository.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/legacy/memory_storage_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/onboarding/country_repository.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/user/get_brand.dart';

import '../demo_data.dart';
import 'fakes.dart';
import 'headless.dart';

/// Starts the app's own dependencies, then swaps in the fakes for everything
/// that would fetch data, and logs in the demo user.
///
/// The export runs as a test, which the analyzer doesn't know, hence the
/// ignores for the plugins' test hooks.
Future<void> setUpDemoDependencies() async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  mockPlatformChannels();

  final brand = GetBrand()();
  // ignore: invalid_use_of_visible_for_testing_member
  PackageInfo.setMockInitialValues(
    appName: brand.appName,
    packageName: brand.appId,
    version: '7.0.0',
    buildNumber: '1',
    buildSignature: '',
  );

  await initializeDependencies();

  dependencyLocator
    ..allowReassignment = true
    ..registerSingleton<ContactRepository>(DemoContactRepository())
    ..registerSingleton<RecentCallRepository>(DemoRecentCallRepository())
    ..registerSingleton<ClientCallsRepository>(DemoClientCallsRepository())
    ..registerSingleton<CallRecordContactPopulator>(
      DemoCallRecordContactPopulator(),
    )
    ..registerSingleton<SharedContactsRepository>(
      DemoSharedContactsRepository(),
    )
    ..registerSingleton<PermissionRepository>(DemoPermissionRepository())
    ..registerSingleton<ConnectivityRepository>(DemoConnectivityRepository())
    ..registerSingleton<ClipboardRepository>(DemoClipboardRepository())
    ..registerSingleton<Resgate>(DemoResgate())
    ..registerSingleton<PhoneNumberRepository>(DemoPhoneNumberRepository())
    ..registerSingleton<CountryRepository>(DemoCountryRepository())
    ..registerSingleton<EnvRepository>(
      DemoEnvRepository(dependencyLocator<EnvRepository>()),
    );

  dependencyLocator<StorageRepository>()
    ..user = DemoData.user
    ..hasCompletedOnboarding = true
    ..availableDestinations = DemoData.destinations
    ..recentOutgoingNumbers = DemoData.recentOutgoingNumbers;
  dependencyLocator<MemoryStorageRepository>().regionNumber =
      DemoData.regionNumber;
  final settings = dependencyLocator<SettingsRepository>();
  await settings.change(
    CallSetting.destination,
    DemoData.appAccount.identifier,
  );
  await settings.change(CallSetting.mobileNumber, fakeMobileNumber);
  await settings.change(
    CallSetting.outgoingNumber,
    const OutgoingNumber.unsuppressed(fakeMobileNumber),
  );

  // Secure storage has no plugin here, so the credentials go back into the
  // stored user once writing them there has failed.
  await pumpEventQueue();
}
