/// Everything the screenshots show. It is all invented, and must stay that way:
/// the images are published in the app stores.
library;

import 'package:flutter_phone_lib/flutter_phone_lib.dart' as fpl;
// The sustained quality is only set by PhoneLib itself otherwise.
// ignore: implementation_imports
import 'package:flutter_phone_lib/src/call/sustained_connection_quality.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/call_records/item.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';
import 'package:vialer/data/models/voipgrid/app_account.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

/// The one fake mobile number, used wherever a contact has a mobile.
const fakeMobileNumber = '+31612345678';

abstract final class DemoData {
  static final user = User(
    uuid: '00000000-0000-4000-8000-000000000001',
    email: 'sanne@brightside.example',
    firstName: 'Sanne',
    lastName: 'Visser',
    token: 'demo',
    appAccountUrl: Uri.parse('https://example.com/api/v2/appaccount/1001/'),
    client: Client(
      id: 1,
      uuid: '00000000-0000-4000-8000-000000000002',
      name: 'Brightside Studio',
      url: Uri.parse('https://example.com/client/1/'),
      voip: ClientVoipConfig(
        middlewareUrl: Uri.parse('https://example.com'),
        sipUrl: Uri.parse('sip.example.com'),
      ),
      outgoingNumbers: outgoingNumbers,
      voicemailAccounts: const [voicemail],
      enabledModules: const [Module.summarizeCallTranscriptions],
    ),
    appAccount: const AppAccount(
      sipUserId: '1001',
      password: 'demo',
      useEncryption: true,
      useOpus: true,
    ),
    permissions: const {
      Permission.canViewColleagues,
      Permission.canSeeClientCalls,
      Permission.canChangeOutgoingNumber,
      Permission.canChangeTemporaryRedirect,
      Permission.canViewVoicemailAccounts,
    },
  );

  /// The numbers the user can call with. The landlines are from a range that is
  /// reserved for fiction.
  static const outgoingNumbers = [
    OutgoingNumber.unsuppressed(fakeMobileNumber),
    OutgoingNumber.unsuppressed('+442079460101', description: 'Reception'),
    OutgoingNumber.unsuppressed('+442079460102', description: 'Sales'),
    OutgoingNumber.unsuppressed('+442079460103', description: 'Support'),
    OutgoingNumber.unsuppressed('+442079460104', description: 'Planning'),
  ];

  static final recentOutgoingNumbers = outgoingNumbers.sublist(1, 3);

  /// The number a call without VoIP is routed through.
  static const regionNumber = '+442079460100';

  /// Only ever shown as dots, on the login page.
  static const password = 'demo-password';

  static const availability = UserAvailabilityStatus.online;

  static const voicemail = VoicemailAccount(
    id: '1',
    name: 'Brightside Studio',
    description: 'Out of office',
  );

  /// The company's calls go to voicemail until tomorrow morning.
  static TemporaryRedirect get temporaryRedirect {
    final now = DateTime.now();

    return TemporaryRedirect(
      endsAt: DateTime(now.year, now.month, now.day + 1, 9),
      destination: const TemporaryRedirectDestination.voicemail(voicemail),
    );
  }

  /// Where calls to the user can ring. They ring on this phone, the app
  /// account, whose id is the one at the end of the user's app account URL.
  static const destinations = <Destination>[
    appAccount,
    Destination.phoneAccount(1002, 'Sanne Visser - Desk phone', 1002, 202),
    Destination.phoneNumber(3, 'Sanne Visser - Mobile', fakeMobileNumber),
  ];

  static const appAccount = Destination.phoneAccount(
    1001,
    'Sanne Visser - App',
    1001,
    201,
  );

  static final colleagues = [
    _colleague('Anouk Meijer', 203, ColleagueAvailabilityStatus.available),
    _colleague(
      'Bas Kramer',
      204,
      ColleagueAvailabilityStatus.busy,
      inCall: true,
    ),
    _colleague('Charlotte de Wit', 205, ColleagueAvailabilityStatus.available),
    _colleague('David Janssen', 206, ColleagueAvailabilityStatus.doNotDisturb),
    _colleague('Eva Bos', 207, ColleagueAvailabilityStatus.available),
    _colleague(
      'Gijs van Dam',
      208,
      ColleagueAvailabilityStatus.availableForColleagues,
    ),
    _colleague('Iris Koster', 209, ColleagueAvailabilityStatus.offline),
    _colleague('Joris Brouwer', 210, ColleagueAvailabilityStatus.available),
    _colleague('Lotte Prins', 211, ColleagueAvailabilityStatus.busy),
    _colleague('Maarten Vos', 212, ColleagueAvailabilityStatus.offline),
  ];

  static const sharedContacts = [
    SharedContact(
      id: 'shared-1',
      companyName: 'Brightside Studio Reception',
      phoneNumbers: [_sharedNumber],
    ),
    SharedContact(
      id: 'shared-2',
      givenName: 'Pieter',
      familyName: 'Groen',
      companyName: 'Groen Facilities',
      phoneNumbers: [_sharedNumber],
    ),
    SharedContact(
      id: 'shared-3',
      companyName: 'Harbour IT Support',
      phoneNumbers: [_sharedNumber],
    ),
  ];

  /// The number typed into the dialer.
  static const dialing = '0612345678';

  /// A call with a customer, a couple of minutes in.
  static final ongoingCall = fpl.CallSessionState(
    activeCall: _amaraCall,
    audioState: _audio(),
  );

  /// The same call, muted and heard through a headset.
  static final mutedCallOnHeadset = fpl.CallSessionState(
    activeCall: _amaraCall,
    audioState: _audio(
      route: fpl.AudioRoute.bluetooth,
      isMicrophoneMuted: true,
    ),
  );

  /// The same call, on a connection PhoneLib judged poor.
  static final callOnPoorConnection = fpl.CallSessionState(
    activeCall: _withSustainedQuality(
      _amaraCall.copyWith(
        mos: 2.3,
        currentMos: 1.9,
        audioStats: const fpl.AudioStats(
          incomingLossRate: 12.4,
          incomingLateRate: 1.6,
          outgoingLossRate: 0.4,
          roundTripDelay: 0.32,
        ),
      ),
      fpl.ConnectionQuality.poor,
    ),
    audioState: _audio(),
  );

  /// Calling a colleague to transfer the call to, with the customer on hold.
  static final transferringCall = fpl.CallSessionState(
    activeCall: _voipCall(
      'Anouk Meijer',
      remoteNumber: '203',
      prettyNumber: '203',
      state: fpl.CallState.connected,
      direction: fpl.CallDirection.outbound,
      duration: 21,
    ),
    inactiveCall: callOnHold.activeCall,
    audioState: _audio(),
  );

  static final callOnHold = fpl.CallSessionState(
    activeCall: _amaraCall.copyWith(
      state: fpl.CallState.heldByLocal,
      isOnHold: true,
    ),
    audioState: _audio(),
  );

  /// Calling a customer, who hasn't picked up yet.
  static final outgoingCall = fpl.CallSessionState(
    activeCall: _voipCall(
      contact('Jasper').chosenName!,
      remoteNumber: fakeMobileNumber,
      prettyNumber: '+31 6 12345678',
      state: fpl.CallState.ringing,
      direction: fpl.CallDirection.outbound,
      duration: 0,
    ),
    audioState: _audio(),
  );

  static final _amaraCall = _voipCall(
    contact('Amara').chosenName!,
    remoteNumber: fakeMobileNumber,
    prettyNumber: '+31 6 12345678',
    state: fpl.CallState.connected,
    direction: fpl.CallDirection.inbound,
    duration: 134,
  );

  static final contacts = [
    _contact('Amara', 'Okafor', company: 'Okafor Architects'),
    _contact('Bram', 'de Jong', company: 'Fietsenmakerij De Jong'),
    _contact('Chloé', 'Martin'),
    _contact('Daniel', 'Weber', company: 'Weber & Söhne'),
    _contact('Elena', 'García', company: 'Casa Verde'),
    _contact('Finn', 'Bakker'),
    _contact('Hannah', 'Schmidt', company: 'Lumen Opticians'),
    _contact('Isabel', 'Costa'),
    _contact('Jasper', 'Mulder', company: 'Mulder Logistics'),
    _contact('Lena', 'Novak'),
    _contact('Mila', 'Peeters', company: 'Peeters Bakery'),
    _contact('Noah', 'Dubois'),
    _contact('Olivia', 'Smit', company: 'Smit Accountancy'),
    _contact('Ruben', 'Hendriks'),
    _contact('Sofia', 'Rossi', company: 'Trattoria Rossi'),
    _contact('Tom', 'Vermeulen'),
  ];

  static Contact contact(String givenName) =>
      contacts.firstWhere((contact) => contact.givenName == givenName);

  static const callSummary =
      'Amara asked about the drawings for the new studio. The first version is '
      'nearly done, and will be sent over by Friday. They would like to go '
      'through it together next week, preferably on Tuesday morning.';

  static const releaseNotes =
      '- Find a colleague faster with the new search\n'
      '- See a summary of your calls in the recents\n'
      '- Fixed a few small problems';

  /// Newest first, as the app lists them.
  static List<CallRecord> get recentCalls {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return [
      _call(
        'Amara',
        Direction.inbound,
        at: today.add(const Duration(hours: 11, minutes: 42)),
        duration: const Duration(minutes: 6, seconds: 13),
        summary: callSummary,
      ),
      _call(
        'Jasper',
        Direction.outbound,
        at: today.add(const Duration(hours: 11, minutes: 5)),
        duration: const Duration(minutes: 2, seconds: 48),
      ),
      _call(
        'Elena',
        Direction.inbound,
        at: today.add(const Duration(hours: 10, minutes: 31)),
        answered: false,
      ),
      _call(
        'Hannah',
        Direction.inbound,
        at: today.add(const Duration(hours: 9, minutes: 17)),
        duration: const Duration(minutes: 12, seconds: 4),
      ),
      _call(
        'Bram',
        Direction.outbound,
        at: today.subtract(const Duration(hours: 7, minutes: 22)),
        duration: const Duration(minutes: 1, seconds: 37),
      ),
      _call(
        'Sofia',
        Direction.inbound,
        at: today.subtract(const Duration(hours: 8, minutes: 3)),
        answered: false,
      ),
      _call(
        'Olivia',
        Direction.outbound,
        at: today.subtract(const Duration(hours: 9, minutes: 46)),
        duration: const Duration(minutes: 4, seconds: 55),
      ),
      _call(
        'Daniel',
        Direction.inbound,
        at: today.subtract(const Duration(hours: 13, minutes: 10)),
        duration: const Duration(minutes: 8, seconds: 21),
      ),
      _call(
        'Mila',
        Direction.outbound,
        at: today.subtract(const Duration(days: 1, hours: 8, minutes: 30)),
        duration: const Duration(seconds: 54),
      ),
      _call(
        'Noah',
        Direction.inbound,
        at: today.subtract(const Duration(days: 1, hours: 9, minutes: 12)),
        duration: const Duration(minutes: 3, seconds: 9),
      ),
    ];
  }

  /// Everyone's calls at the company, as the "All" tab of the recents shows
  /// them. Newest first. Answered incoming calls last whole minutes, as their
  /// German line is otherwise too long for the Play Store phone.
  static List<CallRecord> get companyCalls {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime at(int hour, int minute) =>
        today.add(Duration(hours: hour, minutes: minute));

    return [
      _companyCall(
        customer: 'Elena',
        colleague: 'Bas Kramer',
        Direction.inbound,
        at: at(11, 56),
        duration: const Duration(minutes: 3),
      ),
      _companyCall(
        customer: 'Jasper',
        colleague: 'Anouk Meijer',
        Direction.outbound,
        at: at(11, 48),
        duration: const Duration(minutes: 2, seconds: 5),
      ),
      _companyCall(
        customer: 'Amara',
        Direction.inbound,
        at: at(11, 42),
        duration: const Duration(minutes: 6),
      ),
      _internalCall(
        'Charlotte de Wit',
        'Eva Bos',
        at: at(11, 20),
        duration: const Duration(minutes: 4, seconds: 40),
      ),
      _companyCall(
        customer: 'Hannah',
        colleague: 'Gijs van Dam',
        Direction.inbound,
        at: at(10, 58),
        answered: false,
      ),
      _companyCall(
        customer: 'Sofia',
        colleague: 'Lotte Prins',
        Direction.outbound,
        at: at(10, 31),
        duration: const Duration(minutes: 7, seconds: 2),
      ),
      _companyCall(
        customer: 'Mila',
        colleague: 'Joris Brouwer',
        Direction.inbound,
        at: at(10, 5),
        duration: const Duration(minutes: 2),
      ),
      _companyCall(
        customer: 'Noah',
        colleague: 'Charlotte de Wit',
        Direction.inbound,
        at: at(9, 40),
        answered: false,
      ),
      _companyCall(
        customer: 'Olivia',
        colleague: 'Eva Bos',
        Direction.outbound,
        at: at(9, 12),
        duration: const Duration(minutes: 5, seconds: 31),
      ),
    ];
  }
}

/// A call between a customer and [colleague], or the user when there is none.
ClientCallRecord _companyCall(
  Direction direction, {
  required String customer,
  required DateTime at,
  String? colleague,
  Duration duration = Duration.zero,
  bool answered = true,
}) {
  final them = CallParty(
    number: fakeMobileNumber,
    type: CallerType.other,
    name: DemoData.contact(customer).chosenName,
  );
  final us = colleague != null
      ? _colleagueParty(colleague)
      : CallParty(
          number: '201',
          type: CallerType.app,
          name: DemoData.user.fullName,
        );
  final isInbound = direction == Direction.inbound;

  return ClientCallRecord(
    id: 'company-$customer-${at.millisecondsSinceEpoch}',
    callType: CallType.outside,
    callDirection: direction,
    answered: answered,
    answeredElsewhere: false,
    duration: duration,
    date: at,
    caller: isInbound ? them : us,
    destination: isInbound ? us : them,
    didTargetColleague: isInbound && colleague != null,
    didTargetLoggedInUser: isInbound && colleague == null,
    wasInitiatedByColleague: !isInbound && colleague != null,
    wasInitiatedByLoggedInUser: !isInbound && colleague == null,
  );
}

ClientCallRecord _internalCall(
  String caller,
  String destination, {
  required DateTime at,
  required Duration duration,
}) => ClientCallRecord(
  id: 'internal-${at.millisecondsSinceEpoch}',
  callType: CallType.colleague,
  callDirection: Direction.outbound,
  answered: true,
  answeredElsewhere: false,
  duration: duration,
  date: at,
  caller: _colleagueParty(caller),
  destination: _colleagueParty(destination),
  didTargetColleague: true,
  didTargetLoggedInUser: false,
  wasInitiatedByColleague: true,
  wasInitiatedByLoggedInUser: false,
);

CallParty _colleagueParty(String name) {
  final colleague = DemoData.colleagues.firstWhere((c) => c.name == name);

  return CallParty(
    number: colleague.number!,
    type: CallerType.app,
    name: name,
  );
}

const _sharedNumber = SharedContactPhoneNumber(
  phoneNumberFlat: fakeMobileNumber,
  phoneNumberPretty: '+31 6 12345678',
  callingCode: '31',
);

Colleague _colleague(
  String name,
  int number,
  ColleagueAvailabilityStatus status, {
  bool inCall = false,
}) => Colleague(
  id: 'colleague-$number',
  name: name,
  context: [if (inCall) const ColleagueContext.inCall()],
  status: status,
  destination: ColleagueDestination(
    number: '$number',
    type: ColleagueDestinationType.app,
  ),
);

Contact _contact(String givenName, String familyName, {String? company}) =>
    Contact(
      givenName: givenName,
      middleName: null,
      familyName: familyName,
      chosenName: '$givenName $familyName',
      avatarPath: null,
      phoneNumbers: const [Item(label: 'mobile', value: fakeMobileNumber)],
      emails: [
        Item(
          label: 'work',
          value: '${givenName.toLowerCase()}@example.com',
        ),
      ],
      identifier: '$givenName-$familyName',
      company: company,
    );

fpl.Call _voipCall(
  String name, {
  required String remoteNumber,
  required String prettyNumber,
  required fpl.CallState state,
  required fpl.CallDirection direction,
  required int duration,
}) => fpl.Call(
  remoteNumber: remoteNumber,
  displayName: name,
  state: state,
  direction: direction,
  duration: duration,
  isOnHold: false,
  uuid: '00000000-0000-4000-8000-${'$duration'.padLeft(12, '0')}',
  mos: 4.4,
  currentMos: 4.4,
  remotePartyHeading: name,
  remotePartySubheading: prettyNumber,
  prettyDuration:
      '${'${duration ~/ 60}'.padLeft(2, '0')}:'
      '${'${duration % 60}'.padLeft(2, '0')}',
  callId: 'demo-call-$duration',
  reason: '',
);

fpl.Call _withSustainedQuality(fpl.Call call, fpl.ConnectionQuality quality) {
  sustainedIncomingQualities[call] = quality;
  return call;
}

/// The phone's earpiece and speaker, and a headset when [route] is one.
fpl.AudioState _audio({
  fpl.AudioRoute route = fpl.AudioRoute.phone,
  bool isMicrophoneMuted = false,
}) => fpl.AudioState(
  currentRoute: route,
  availableRoutes: [
    fpl.AudioRoute.phone,
    fpl.AudioRoute.speaker,
    if (route == fpl.AudioRoute.bluetooth) fpl.AudioRoute.bluetooth,
  ],
  isMicrophoneMuted: isMicrophoneMuted,
  bluetoothRoutes: const [],
);

CallRecord _call(
  String givenName,
  Direction direction, {
  required DateTime at,
  Duration duration = Duration.zero,
  bool answered = true,
  String? summary,
}) {
  final contact = DemoData.contact(givenName);
  final them = CallParty(
    number: fakeMobileNumber,
    type: CallerType.other,
    name: contact.chosenName,
  );
  final me = CallParty(
    number: '1001',
    type: CallerType.app,
    name: DemoData.user.fullName,
  );
  final isInbound = direction == Direction.inbound;

  return CallRecord.withContact(
    id: '$givenName-${at.millisecondsSinceEpoch}',
    callType: CallType.outside,
    callDirection: direction,
    answered: answered,
    answeredElsewhere: false,
    duration: duration,
    date: at,
    caller: isInbound ? them : me,
    destination: isInbound ? me : them,
    contact: contact,
    summary: summary,
  );
}
