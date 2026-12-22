/// Stand-ins for everything that would reach the network, the phone's contacts
/// or the VoIP library. Anything not faked here throws, so a screen that starts
/// depending on more shows up as a failed export rather than a wrong image.
library;

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/colltacts/contact_populator.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/onboarding/country.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/call_records/client/client_calls.dart';
import 'package:vialer/data/repositories/call_records/personal/recent_call_repository.dart';
import 'package:vialer/data/repositories/clipboard/clipboard_repository.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/onboarding/country_repository.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../demo_data.dart';

mixin _Unfaked {
  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '$runtimeType.${invocation.memberName} is not faked for the screenshots',
  );
}

class DemoContactRepository with _Unfaked implements ContactRepository {
  @override
  Future<List<Contact>> getContacts({bool latest = false}) async =>
      DemoData.contacts;

  /// The app forgets the contacts when it may no longer see them.
  @override
  Future<void> cleanUp() async {}
}

class DemoSharedContactsRepository
    with _Unfaked
    implements SharedContactsRepository {
  @override
  Future<List<SharedContact>> getSharedContacts(User user) async =>
      DemoData.sharedContacts;
}

/// Every permission the app asks for has been granted, except [exceptions].
class DemoPermissionRepository with _Unfaked implements PermissionRepository {
  static var exceptions = const <Permission, PermissionStatus>{};

  @override
  Future<PermissionStatus> getPermissionStatus(Permission permission) async =>
      exceptions[permission] ?? PermissionStatus.granted;

  @override
  Future<PermissionStatus> requestPermission(Permission permission) async =>
      PermissionStatus.granted;
}

/// Connected, so screens show statuses as live. The statuses themselves are
/// handed to the cubits that would receive them from it.
class DemoResgate with _Unfaked implements Resgate {
  @override
  bool isConnected = true;

  @override
  Future<void> refresh() async {}
}

/// Nothing copied, so the dialer offers no paste.
class DemoClipboardRepository with _Unfaked implements ClipboardRepository {
  @override
  Future<String?> getClipboardText() async => null;

  @override
  Future<bool> hasPhoneNumberInClipboard() async => false;
}

class DemoConnectivityRepository
    with _Unfaked
    implements ConnectivityRepository {
  static var type = ConnectivityType.wifi;

  @override
  Future<ConnectivityType> get currentType async => type;

  @override
  Stream<ConnectivityType> get statusStream => const Stream.empty();
}

class DemoRecentCallRepository with _Unfaked implements RecentCallRepository {
  /// Gives only the missed calls even before the filter is turned on, so the
  /// rows don't change when it is. The app's avatars keep the initials of
  /// whichever call was in their row before.
  static var onlyMissedFromTheStart = false;

  /// Gives no calls at all, as for someone who hasn't called yet.
  static var isEmpty = false;

  @override
  Future<List<CallRecord>> getRecentCalls({
    required int page,
    bool onlyMissedCalls = false,
    Iterable<Contact> contacts = const [],
  }) async => page > 1 || isEmpty
      ? const []
      : [
          for (final call in DemoData.recentCalls)
            if (!(onlyMissedCalls || onlyMissedFromTheStart) || call.wasMissed)
              call,
        ];
}

class DemoClientCallsRepository with _Unfaked implements ClientCallsRepository {
  @override
  Future<List<ClientCallRecord>> getCalls({
    required bool onlyMissedCalls,
    int page = 1,
  }) async => page > 1
      ? const []
      : [
          for (final call in DemoData.companyCalls.cast<ClientCallRecord>())
            if (!onlyMissedCalls || (call.wasMissed && call.isInbound)) call,
        ];
}

/// Every demo contact shares the one fake mobile number, so matching on the
/// number would give every call the same contact. The demo calls come with
/// theirs already.
class DemoCallRecordContactPopulator
    with _Unfaked
    implements CallRecordContactPopulator {
  @override
  Future<List<CallRecordWithContact>> populate(
    List<CallRecord> callRecords,
  ) async => callRecords.cast<CallRecordWithContact>();

  /// The customer in each company call by name, colleagues have no contact.
  @override
  Future<List<ClientCallRecordWithContact>> populateForClientCalls(
    List<ClientCallRecord> callRecords,
  ) async => [
    for (final call in callRecords)
      call.withContact(
        callerContact: _contactNamed(call.caller.name),
        destinationContact: _contactNamed(call.destination.name),
      ),
  ];

  Contact? _contactNamed(String? name) =>
      DemoData.contacts.firstWhereOrNull((c) => c.chosenName == name);
}

/// The countries the app lists first, which the phone number library would
/// give with all the others.
class DemoCountryRepository with _Unfaked implements CountryRepository {
  @override
  Future<Iterable<Country>> getCountries() async => const [
    Country(name: 'Belgium', isoCode: 'BE', callingCode: '32'),
    Country(name: 'Germany', isoCode: 'DE', callingCode: '49'),
    Country(name: 'Netherlands', isoCode: 'NL', callingCode: '31'),
    Country(name: 'South Africa', isoCode: 'ZA', callingCode: '27'),
  ];
}

/// Every number is the one fake mobile number, which is valid.
class DemoPhoneNumberRepository with _Unfaked implements PhoneNumberRepository {
  @override
  Future<ValidationResult> validate(
    String number, {
    bool acceptExtension = false,
  }) async => const ValidationResult.valid(
    pretty: '+31 6 12345678',
    flat: fakeMobileNumber,
    type: PhoneNumberType.mobile,
    callingCode: '31',
    countryCode: 'NL',
    location: 'Netherlands',
  );
}

/// The environment of a release build, with the demo user's credentials
/// instead of a developer's, which the login page fills in when asserts are on,
/// as they are here.
class DemoEnvRepository extends EnvRepository {
  DemoEnvRepository(this._env);

  final EnvRepository _env;

  @override
  String get(String key) => switch (key) {
    'IS_PRODUCTION' => 'true',
    'DEV_USERNAME' => DemoData.user.email,
    'DEV_PASSWORD' => DemoData.password,
    _ => _env.get(key),
  };
}

/// Holds [state] without starting the VoIP library.
class DemoCallerCubit extends Cubit<CallerState>
    with _Unfaked
    implements CallerCubit {
  DemoCallerCubit([super.state = const CanCall()]);

  @override
  CallProcessState get processState => state as CallProcessState;

  @override
  Future<void> checkPhonePermission() async {}

  @override
  Future<void> requestPermission() async {}

  /// The app holds the call when starting a transfer.
  @override
  Future<void> holdVoipCall() async {}

  /// Moves on to [state], for what the app only shows when it changes.
  void moveTo(CallerState state) => emit(state);
}
