import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/payloads/user_availability_changed.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/events/logged_in_user_availability_changed.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/presentation/features/settings/widgets/header/widget.dart';
import 'package:vialer/presentation/shared/controllers/user_availability_status_builder/cubit.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../settings_test_helpers.dart';

void main() {
  late User user;
  late EventBus eventBus;

  setUp(() async {
    user = await registerUserWithSettings(
      user: TestFactory.user(
        firstName: 'Jan',
        preposition: 'de',
        lastName: 'Vries',
        email: 'jan@example.com',
      ),
    );
    eventBus = registerEventBus();
  });

  Future<void> pumpHeader(WidgetTester tester) async {
    final availability = MockUserAvailabilityStatusCubit();
    when(availability.state).thenReturn(
      const UserAvailabilityStatusState(UserAvailabilityStatus.online),
    );
    when(availability.stream).thenAnswer((_) => const Stream.empty());
    await tester.pumpLocalizedWidget(
      BlocProvider<UserAvailabilityStatusCubit>.value(
        value: availability,
        child: Header(user: user),
      ),
    );
  }

  testWidgets('shows the full name and email', (tester) async {
    await pumpHeader(tester);

    expect(find.text('Jan de Vries'), findsOneWidget);
    expect(find.text('jan@example.com'), findsOneWidget);
  });

  testWidgets('adds the internal number once it is known', (tester) async {
    await pumpHeader(tester);

    eventBus.broadcast(
      const LoggedInUserAvailabilityChanged(
        availability: UserAvailabilityChangedPayload(
          userUuid: 'uuid',
          hasLinkedDestinations: true,
          internalNumber: 241,
          availability: ColleagueAvailabilityStatus.available,
          userStatus: ColleagueAvailabilityStatus.available,
          context: [],
        ),
        userAvailabilityStatus: UserAvailabilityStatus.online,
        isRingingDeviceOffline: false,
      ),
    );
    await tester.pump();

    expect(find.text('241 - jan@example.com'), findsOneWidget);
  });
}
