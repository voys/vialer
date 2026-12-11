import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/refresh/tasks/user_has_feature_announcements.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/business_insights/feature_announcements/feature_announcements_repository.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockFeatureAnnouncementsRepository repository;
  late User user;

  setUp(() async {
    repository = MockFeatureAnnouncementsRepository();
    registerMock<FeatureAnnouncementsRepository>(repository);
    user = TestFactory.user();
    await registerInMemoryStorage(user: user);
  });

  for (final hasUnread in [true, false]) {
    test('stores that there are unread announcements: $hasUnread', () async {
      when(
        repository.hasUnreadFeatureAnnouncements(),
      ).thenAnswer((_) async => hasUnread);

      final mutator = await const RefreshUserHasUnreadFeatureAnnouncements()(
        user,
      );

      expect(mutator(user), same(user));
      expect(
        user.settings.get(AppSetting.hasUnreadFeatureAnnouncements),
        hasUnread,
      );
    });
  }

  test('keeps the stored value when the request fails', () async {
    await user.settings.change(AppSetting.hasUnreadFeatureAnnouncements, true);
    when(
      repository.hasUnreadFeatureAnnouncements(),
    ).thenAnswer((_) async => throw Exception('offline'));

    final mutator = await const RefreshUserHasUnreadFeatureAnnouncements()(
      user,
    );

    expect(mutator(user), same(user));
    expect(user.settings.get(AppSetting.hasUnreadFeatureAnnouncements), true);
  });
}
