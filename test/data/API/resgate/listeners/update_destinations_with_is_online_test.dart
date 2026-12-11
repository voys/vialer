import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/listeners/update_destinations_with_is_online.dart';
import 'package:vialer/data/API/resgate/payloads/device.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/events/user_devices_changed.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockDestinationRepository destinations;
  late List<EventBusEvent> events;

  setUp(() async {
    await registerInMemoryStorage(
      user: TestFactory.user(
        uuid: 'user-uuid',
        client: TestFactory.client(uuid: 'client-uuid'),
      ),
    );
    destinations = MockDestinationRepository();
    registerMock<DestinationRepository>(destinations);
    events = [];
    registerEventBus().stream.listen(events.add);
  });

  const device = DevicePayload(
    accountId: 123456789,
    isSipRegistered: true,
    hasAppRegistration: false,
    isOnline: false,
  );

  test('updates the online status and broadcasts the destinations', () async {
    final updated = [TestFactory.phoneAccount(accountId: 123456789)];
    when(destinations.availableDestinations).thenReturn(updated);

    await UpdateDestinationWithIsOnline().handle(device);
    await pumpEventQueue();

    verify(destinations.updateIsOnline(123456789, false));
    expect(events, [UserDevicesChanged(updated)]);
  });

  test('parses the device payload', () {
    expect(
      DevicePayload.fromJson({
        'account_id': 123456789,
        'is_sip_registered': true,
        'has_appregistration': false,
        'is_online': false,
      }),
      device,
    );
  });

  test('subscribes to the devices of the logged in user', () {
    expect(
      UpdateDestinationWithIsOnline().resourceToSubscribeTo,
      'availability.client.client-uuid.user.user-uuid.device',
    );
  });

  test('handles numbered devices only', () {
    final regex = UpdateDestinationWithIsOnline().resourceToHandle;
    const prefix = 'availability.client.client-uuid.user.user-uuid.device';

    expect(regex.hasMatch('$prefix.123'), isTrue);
    expect(regex.hasMatch('$prefix.abc'), isFalse);
    expect(regex.hasMatch(prefix), isFalse);
    expect(
      regex.hasMatch('availability.client.client-uuid.user.other.device.1'),
      isFalse,
    );
  });

  test('handles device payloads only', () {
    final listener = UpdateDestinationWithIsOnline();

    expect(listener.shouldHandle(device), isTrue);
  });
}
