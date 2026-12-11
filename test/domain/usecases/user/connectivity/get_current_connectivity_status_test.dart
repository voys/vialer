import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/domain/usecases/user/connectivity/get_current_connectivity_status.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('returns the current connectivity type', () async {
    final repository = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(repository);
    when(repository.currentType).thenAnswer((_) async => ConnectivityType.wifi);

    expect(
      await GetCurrentConnectivityTypeUseCase()(),
      ConnectivityType.wifi,
    );
  });
}
