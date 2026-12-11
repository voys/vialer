import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';

void main() {
  test('only none is not connected', () {
    expect(ConnectivityType.mobile.isConnected, isTrue);
    expect(ConnectivityType.wifi.isConnected, isTrue);
    expect(ConnectivityType.none.isConnected, isFalse);
  });
}
