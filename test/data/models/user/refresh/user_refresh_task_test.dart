import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/refresh/user_refresh_task.dart';

void main() {
  test('all contains every task', () {
    expect(UserRefreshTask.all, UserRefreshTask.values);
  });

  test('minimal contains the frequently changing tasks', () {
    expect(UserRefreshTask.minimal, [
      UserRefreshTask.userCore,
      UserRefreshTask.userDetails,
      UserRefreshTask.clientTemporaryRedirect,
      UserRefreshTask.userHasFeatureAnnouncements,
    ]);
  });

  test('only the user core task has no performer', () {
    for (final task in UserRefreshTask.values) {
      expect(
        task.performer == null,
        task == UserRefreshTask.userCore,
        reason: '$task',
      );
    }
  });
}
