import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/repositories/legacy/memory_storage_repository.dart';
import 'package:vialer/domain/usecases/calling/call_through/clear_call_through_region_number.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('forgets the stored region number', () {
    final memory = registerMock<MemoryStorageRepository>(
      MemoryStorageRepository(),
    )..regionNumber = TestFactory.phoneNumber();

    ClearCallThroughRegionNumberUseCase()();

    expect(memory.regionNumber, isNull);
  });
}
