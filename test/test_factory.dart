import 'dart:convert';

import 'package:faker/faker.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart'
    show
        AudioRoute,
        AudioState,
        AudioStats,
        BluetoothAudioRoute,
        Call,
        CallDirection,
        CallSessionState,
        CallState,
        ConnectionQuality,
        Event,
        Reason;
// Lets tests set what PhoneLib sets on the calls it delivers.
// ignore: implementation_imports
import 'package:flutter_phone_lib/src/call/sustained_connection_quality.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/call_records/item.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/onboarding/country.dart';
import 'package:vialer/data/models/opening_hours_basic/opening_hours.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/user/brand.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/info/build_info.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';
import 'package:vialer/data/models/voipgrid/app_account.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';

/// Creates real objects populated with fake but realistic data, so tests only
/// set the fields they care about.
///
/// Always create test objects through here rather than by hand. Add a missing
/// method first, using [faker] for defaults.
class TestFactory {
  static final _random = RandomGenerator(seed: 5462134);
  static final faker = Faker.withGenerator(_random);

  static Uri url() => Uri.parse('https://${faker.internet.domainName()}');

  /// A Dutch mobile number, always the same so tests read predictably.
  static const mobileNumber = '+31612345678';

  static String phoneNumber() =>
      '+3120${faker.randomGenerator.numberOfLength(7)}';

  static String internalNumber() =>
      faker.randomGenerator.integer(999, min: 200).toString();

  static Brand brand({
    String identifier = 'vialer',
    String? appName,
    Uri? signUpUrl,
    Uri? supportUrl,
    Uri? supportUrlNL,
  }) {
    final fakeUrl = url();
    return Brand(
      identifier: identifier,
      appId: 'com.voipgrid.$identifier',
      appName: appName ?? 'Vialer',
      url: fakeUrl,
      middlewareUrl: fakeUrl,
      voipgridUrl: fakeUrl,
      sipUrl: fakeUrl,
      businessAvailabilityUrl: fakeUrl,
      openingHoursBasicUrl: fakeUrl,
      resgateUrl: fakeUrl,
      privacyPolicyUrl: fakeUrl,
      signUpUrl: signUpUrl,
      availabilityServiceUrl: fakeUrl,
      sharedContactsUrl: fakeUrl,
      phoneNumberValidationUrl: fakeUrl,
      featureAnnouncementsUrl: fakeUrl,
      supportUrl: supportUrl,
      supportUrlNL: supportUrlNL,
    );
  }

  static ClientVoipConfig clientVoipConfig({
    Uri? middlewareUrl,
    Uri? sipUrl,
  }) => ClientVoipConfig(
    middlewareUrl: middlewareUrl ?? url(),
    sipUrl: sipUrl ?? url(),
  );

  static Client client({
    int? id,
    String? uuid,
    String? name,
    ClientVoipConfig? voip,
    Iterable<OutgoingNumber> outgoingNumbers = const [],
    List<Module> enabledModules = const [],
  }) => Client(
    id: id ?? faker.randomGenerator.integer(100000),
    uuid: uuid ?? faker.guid.guid(),
    name: name ?? faker.company.name(),
    url: url(),
    voip: voip ?? clientVoipConfig(),
    outgoingNumbers: outgoingNumbers,
    enabledModules: enabledModules,
  );

  static AppAccount appAccount({
    String? sipUserId,
    String? password,
    bool useEncryption = true,
    bool useOpus = true,
  }) => AppAccount(
    sipUserId: sipUserId ?? faker.randomGenerator.numberOfLength(9),
    password: password ?? faker.internet.password(),
    useEncryption: useEncryption,
    useOpus: useOpus,
  );

  static User user({
    String? uuid,
    String? email,
    String? firstName,
    String preposition = '',
    String? lastName,
    String? token,
    Uri? appAccountUrl,
    String? webphoneAccountId,
    Client? client,
    AppAccount? appAccount,
    Permissions permissions = const {},
  }) => User(
    uuid: uuid ?? faker.guid.guid(),
    email: email ?? faker.internet.email(),
    firstName: firstName ?? faker.person.firstName(),
    preposition: preposition,
    lastName: lastName ?? faker.person.lastName(),
    token: token ?? faker.jwt.valid(),
    appAccountUrl: appAccountUrl,
    webphoneAccountId: webphoneAccountId,
    client: client ?? TestFactory.client(),
    appAccount: appAccount,
    permissions: permissions,
  );

  static CallParty callParty({
    String? number,
    CallerType type = CallerType.other,
    String? name,
  }) => CallParty(
    number: number ?? phoneNumber(),
    type: type,
    name: name ?? faker.person.name(),
  );

  static CallRecord callRecord({
    String? id,
    CallType callType = CallType.outside,
    Direction callDirection = Direction.inbound,
    bool answered = true,
    bool answeredElsewhere = false,
    Duration? duration,
    DateTime? date,
    CallParty? caller,
    CallParty? destination,
    String? summary,
  }) => CallRecord.withoutContact(
    id: id ?? faker.guid.guid(),
    callType: callType,
    callDirection: callDirection,
    answered: answered,
    answeredElsewhere: answeredElsewhere,
    duration: duration ?? Duration(seconds: faker.randomGenerator.integer(600)),
    date: date ?? faker.date.dateTime(minYear: 2024, maxYear: 2026),
    caller: caller ?? callParty(),
    destination:
        destination ??
        callParty(number: internalNumber(), type: CallerType.account),
    summary: summary,
  );

  static ClientCallRecord clientCallRecord({
    String? id,
    CallType callType = CallType.outside,
    Direction callDirection = Direction.inbound,
    bool answered = true,
    bool answeredElsewhere = false,
    Duration? duration,
    DateTime? date,
    CallParty? caller,
    CallParty? destination,
    bool didTargetColleague = false,
    bool didTargetLoggedInUser = false,
    bool wasInitiatedByColleague = false,
    bool wasInitiatedByLoggedInUser = false,
  }) =>
      CallRecord.client(
            id: id ?? faker.guid.guid(),
            callType: callType,
            callDirection: callDirection,
            answered: answered,
            answeredElsewhere: answeredElsewhere,
            duration:
                duration ??
                Duration(seconds: faker.randomGenerator.integer(600)),
            date: date ?? faker.date.dateTime(minYear: 2024, maxYear: 2026),
            caller: caller ?? callParty(),
            destination:
                destination ??
                callParty(number: internalNumber(), type: CallerType.account),
            didTargetColleague: didTargetColleague,
            didTargetLoggedInUser: didTargetLoggedInUser,
            wasInitiatedByColleague: wasInitiatedByColleague,
            wasInitiatedByLoggedInUser: wasInitiatedByLoggedInUser,
          )
          as ClientCallRecord;

  static Item item({String? label, String? value}) => Item(
    label: label ?? 'mobile',
    value: value ?? phoneNumber(),
  );

  static Contact contact({
    String? givenName,
    String? middleName,
    String? familyName,
    String? chosenName,
    String? avatarPath,
    List<Item>? phoneNumbers,
    List<Item> emails = const [],
    String? identifier,
    String? company,
  }) => Contact(
    givenName: givenName ?? faker.person.firstName(),
    middleName: middleName,
    familyName: familyName ?? faker.person.lastName(),
    chosenName: chosenName,
    avatarPath: avatarPath,
    phoneNumbers: phoneNumbers ?? [item()],
    emails: emails,
    identifier: identifier ?? faker.guid.guid(),
    company: company,
  );

  static SharedContactPhoneNumber sharedContactPhoneNumber({
    String? phoneNumberFlat,
    String? phoneNumberPretty,
    String? callingCode = '31',
  }) => SharedContactPhoneNumber(
    phoneNumberFlat: phoneNumberFlat ?? phoneNumber(),
    phoneNumberPretty: phoneNumberPretty,
    callingCode: callingCode,
  );

  static SharedContact sharedContact({
    String? id,
    String? givenName,
    String? familyName,
    String? companyName,
    List<SharedContactPhoneNumber>? phoneNumbers,
  }) => SharedContact(
    id: id ?? faker.guid.guid(),
    givenName: givenName ?? faker.person.firstName(),
    familyName: familyName ?? faker.person.lastName(),
    companyName: companyName,
    phoneNumbers: phoneNumbers ?? [sharedContactPhoneNumber()],
  );

  static ConnectedColleague colleague({
    String? id,
    String? name,
    List<ColleagueContext> context = const [],
    ColleagueAvailabilityStatus? status = ColleagueAvailabilityStatus.available,
    ColleagueDestination? destination,
  }) =>
      Colleague(
            id: id ?? faker.guid.guid(),
            name: name ?? faker.person.name(),
            context: context,
            status: status,
            destination:
                destination ??
                ColleagueDestination(
                  number: internalNumber(),
                  type: ColleagueDestinationType.app,
                ),
          )
          as ConnectedColleague;

  static UnconnectedVoipAccount unconnectedVoipAccount({
    String? id,
    String? name,
    String? number,
  }) =>
      Colleague.unconnectedVoipAccount(
            id: id ?? faker.guid.guid(),
            name: name ?? faker.person.name(),
            number: number ?? internalNumber(),
          )
          as UnconnectedVoipAccount;

  static UnsuppressedOutgoingNumber outgoingNumber({
    String? number,
    String? description,
  }) =>
      OutgoingNumber.unsuppressed(
            number ?? phoneNumber(),
            description: description,
          )
          as UnsuppressedOutgoingNumber;

  static PhoneAccount phoneAccount({
    int? id,
    String? description,
    int? accountId,
    int? internalNumber,
    bool isOnline = true,
  }) =>
      Destination.phoneAccount(
            id ?? faker.randomGenerator.integer(100000),
            description ?? faker.lorem.word(),
            accountId ?? faker.randomGenerator.integer(100000),
            internalNumber ?? faker.randomGenerator.integer(999, min: 200),
            isOnline: isOnline,
          )
          as PhoneAccount;

  static PhoneNumber fixedDestination({
    int? id,
    String? description,
    String? phoneNumber,
  }) =>
      Destination.phoneNumber(
            id ?? faker.randomGenerator.integer(100000),
            description ?? faker.lorem.word(),
            phoneNumber ?? TestFactory.phoneNumber(),
          )
          as PhoneNumber;

  static VoicemailAccount voicemailAccount({
    String? id,
    String? name,
    String? description,
    String? uuid,
  }) => VoicemailAccount(
    id: id ?? faker.randomGenerator.integer(100000).toString(),
    name: name ?? faker.lorem.word(),
    description: description,
    uuid: uuid ?? faker.guid.guid(),
  );

  static TemporaryRedirect temporaryRedirect({
    String? id,
    DateTime? endsAt,
    TemporaryRedirectDestination? destination,
  }) => TemporaryRedirect(
    id: id ?? faker.guid.guid(),
    endsAt:
        endsAt ?? faker.date.dateTimeBetween(DateTime(2027), DateTime(2028)),
    destination:
        destination ??
        TemporaryRedirectDestination.voicemail(voicemailAccount()),
  );

  static OpeningHoursModule openingHoursModule({String? id, String? name}) =>
      OpeningHoursModule(
        id: id ?? faker.guid.guid(),
        name: name ?? faker.company.name(),
      );

  /// A call as reported by the native phone library.
  static Call voipCall({
    CallDirection direction = CallDirection.outbound,
    CallState state = CallState.connected,
    int? duration,
    String? remoteNumber,
    bool isOnHold = false,
    double mos = 4.2,
    double currentMos = 4.2,
    String? remotePartyHeading,
    String remotePartySubheading = '',
    String prettyDuration = '',
    AudioStats? audioStats,
  }) => Call(
    remoteNumber: remoteNumber ?? phoneNumber(),
    displayName: faker.person.name(),
    state: state,
    direction: direction,
    duration: duration ?? faker.randomGenerator.integer(600),
    isOnHold: isOnHold,
    uuid: faker.guid.guid(),
    mos: mos,
    currentMos: currentMos,
    remotePartyHeading: remotePartyHeading ?? faker.person.name(),
    remotePartySubheading: remotePartySubheading,
    prettyDuration: prettyDuration,
    callId: faker.guid.guid(),
    reason: '',
    audioStats: audioStats,
  );

  /// Gives [call] the sustained incoming quality PhoneLib would have tracked
  /// for it. A copy of [call] doesn't keep it.
  static Call withSustainedQuality(Call call, ConnectionQuality quality) {
    sustainedIncomingQualities[call] = quality;
    return call;
  }

  static AudioState audioState({
    AudioRoute currentRoute = AudioRoute.phone,
    Iterable<AudioRoute> availableRoutes = const [
      AudioRoute.phone,
      AudioRoute.speaker,
    ],
    String? bluetoothDeviceName,
    bool isMicrophoneMuted = false,
    Iterable<BluetoothAudioRoute> bluetoothRoutes = const [],
  }) => AudioState(
    currentRoute: currentRoute,
    availableRoutes: availableRoutes,
    bluetoothDeviceName: bluetoothDeviceName,
    isMicrophoneMuted: isMicrophoneMuted,
    bluetoothRoutes: bluetoothRoutes,
  );

  static BluetoothAudioRoute bluetoothAudioRoute({String? name}) {
    // Android uses the device name as its identifier as well.
    final deviceName = name ?? faker.lorem.word();
    return BluetoothAudioRoute(displayName: deviceName, identifier: deviceName);
  }

  static CallSessionState callSessionState({
    Call? activeCall,
    Call? inactiveCall,
    AudioState? audioState,
  }) => CallSessionState(
    activeCall: activeCall ?? voipCall(),
    inactiveCall: inactiveCall,
    audioState: audioState ?? TestFactory.audioState(),
  );

  /// A call session without any calls, e.g. after the last call ended.
  static CallSessionState idleCallSessionState({AudioState? audioState}) =>
      CallSessionState(audioState: audioState ?? TestFactory.audioState());

  /// An event as sent by the native phone library, [type] being one of its
  /// call session events such as `CallConnected`.
  static Event voipEvent(Type type, {CallSessionState? state}) =>
      Event.fromJson({
        'type': '$type',
        'state': jsonDecode(jsonEncode(state ?? callSessionState())),
      });

  /// A failed call setup as sent by the native phone library, [type] being
  /// `OutgoingCallSetupFailed` or `IncomingCallSetupFailed`.
  static Event voipCallSetupFailedEvent(
    Type type, {
    Reason reason = Reason.unableToRegister,
  }) => Event.fromJson({'type': '$type', 'reason': reason.toJson()});

  static Country country({
    String name = 'Netherlands',
    String isoCode = 'NL',
    String callingCode = '31',
  }) => Country(name: name, isoCode: isoCode, callingCode: callingCode);

  static ValidPhoneNumberResult validPhoneNumberResult({
    String? pretty,
    String? flat,
    PhoneNumberType type = PhoneNumberType.mobile,
  }) =>
      ValidationResult.valid(
            pretty: pretty ?? '+31 6 12345678',
            flat: flat ?? mobileNumber,
            type: type,
            callingCode: '31',
            countryCode: 'NL',
            location: 'Netherlands',
          )
          as ValidPhoneNumberResult;

  static BuildInfo buildInfo({
    String? version,
    String packageName = 'com.voipgrid.vialer',
    bool isProduction = true,
  }) => BuildInfo(
    version: version ?? '7.${faker.randomGenerator.integer(99)}.0',
    packageName: packageName,
    isProduction: isProduction,
  );
}
