import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/domain/usecases/user/connectivity/get_connectivity_status_stream.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('emits connectivity changes', () {
    final repository = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(repository);
    when(repository.statusStream).thenAnswer(
      (_) => Stream.fromIterable([
        ConnectivityType.mobile,
        ConnectivityType.none,
      ]),
    );

    expect(
      GetConnectivityTypeStreamUseCase()(),
      emitsInOrder([ConnectivityType.mobile, ConnectivityType.none, emitsDone]),
    );
  });
}
