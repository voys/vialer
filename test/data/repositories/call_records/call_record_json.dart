/// A call record as returned by the VoIPGRID call APIs.
Map<String, dynamic> callRecordJson({
  String id = 'call-id',
  String type = 'external_call',
  bool answered = true,
  bool isAnsweredElsewhere = false,
  String startTime = '2026-11-30T10:15:00Z',
  String direction = 'incoming',
  int durationInSeconds = 75,
  Map<String, dynamic>? from,
  Map<String, dynamic>? to,
  String? summary,
}) => {
  'id': id,
  'type': type,
  'answered': answered,
  'is_answered_elsewhere': isAnsweredElsewhere,
  'start_time': startTime,
  'direction': direction,
  'duration_in_seconds': durationInSeconds,
  'from':
      from ??
      {
        'type': 'other',
        'phone_number': '+31201234567',
        'dialed_number': '+31207654321',
        'caller_name': 'Acme',
      },
  'to':
      to ??
      {
        'type': 'app',
        'phone_number': '+31207654321',
        'voip_account': voipAccountJson(),
      },
  'summary': summary,
};

Map<String, dynamic> voipAccountJson({
  int id = 101,
  String internalNumber = '201',
  String? description = 'Mobile app',
}) => {
  'id': id,
  'internal_number': internalNumber,
  'description': description,
};
