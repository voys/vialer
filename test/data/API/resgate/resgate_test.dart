import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockColleaguesRepository colleagues;

  setUp(() {
    colleagues = MockColleaguesRepository();
    registerMock<ColleaguesRepository>(colleagues);
    when(colleagues.fetchColleagues(any)).thenAnswer((_) async => []);
    registerEventBus();
  });

  test('is not connected initially', () async {
    await registerInMemoryStorage();

    expect(Resgate().isConnected, isFalse);
  });

  test('does not connect without authentication', () async {
    await registerInMemoryStorage(user: TestFactory.user());
    final resgate = Resgate();

    await resgate.connect();

    expect(resgate.isConnected, isFalse);
  });

  test('disconnecting while not connected does nothing', () async {
    await registerInMemoryStorage();
    final resgate = Resgate();

    await resgate.disconnect();

    expect(resgate.isConnected, isFalse);
  });

  test('a refresh lets the listeners refresh their data', () async {
    await registerInMemoryStorage(user: TestFactory.user());
    final resgate = Resgate();

    await resgate.refresh();

    verify(colleagues.fetchColleagues(any)).called(1);
    expect(resgate.isConnected, isFalse);
  });
}
