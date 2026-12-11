import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/business_insights/feature_announcements/feature_announcements_repository.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/details/user_details.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';
import 'package:vialer/presentation/shared/widgets/user_data_refresher/widget.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  late User user;
  late MockAuthRepository auth;

  setUp(() async {
    user = TestFactory.user();
    await registerInMemoryStorage(
      user: user,
      values: {'has_completed_onboarding': true},
    );
    registerEventBus();
    auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);
    registerMock<VoipRepository>(MockVoipRepository());
    registerMock<RegisterToMiddlewareUseCase>(
      MockRegisterToMiddlewareUseCase(),
    );
    registerMock<UserDetailsRepository>(MockUserDetailsRepository());
    registerMock<FeatureAnnouncementsRepository>(
      MockFeatureAnnouncementsRepository(),
    );
    registerMock<DestinationRepository>(MockDestinationRepository());
    registerMock<MetricsRepository>(MockMetricsRepository());

    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => user);
  });

  Future<void> pumpRefresher(WidgetTester tester) async {
    await tester.pumpLocalizedWidget(
      const UserDataRefresher(child: Text('child')),
    );
    await tester.pump();
  }

  testWidgets('shows its child', (tester) async {
    await pumpRefresher(tester);

    expect(find.text('child'), findsOneWidget);
  });

  testWidgets('refreshes the user once shown', (tester) async {
    await pumpRefresher(tester);

    verify(auth.getUserFromCredentials(any)).called(1);
  });

  testWidgets('does not refresh again within a minute', (tester) async {
    await pumpRefresher(tester);
    clearInteractions(auth);

    await tester.pump(const Duration(seconds: 10));

    verifyNever(auth.getUserFromCredentials(any));
  });

  testWidgets('stops refreshing once removed', (tester) async {
    await pumpRefresher(tester);
    await tester.pumpWidget(const SizedBox());
    clearInteractions(auth);

    await tester.pump(const Duration(seconds: 30));

    verifyNever(auth.getUserFromCredentials(any));
  });
}
