import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';

void main() {
  final cases = {
    [ConnectivityResult.mobile]: ConnectivityType.mobile,
    [ConnectivityResult.wifi]: ConnectivityType.wifi,
    [ConnectivityResult.ethernet]: ConnectivityType.wifi,
    [ConnectivityResult.vpn]: ConnectivityType.wifi,
    [ConnectivityResult.other]: ConnectivityType.wifi,
    [ConnectivityResult.bluetooth]: ConnectivityType.none,
    [ConnectivityResult.none]: ConnectivityType.none,
    <ConnectivityResult>[]: ConnectivityType.none,
    [ConnectivityResult.wifi, ConnectivityResult.mobile]:
        ConnectivityType.mobile,
    [ConnectivityResult.vpn, ConnectivityResult.none]: ConnectivityType.wifi,
  };

  for (final MapEntry(key: results, value: type) in cases.entries) {
    test('maps $results to $type', () {
      expect(results.toDomainEntity(), type);
    });
  }
}
