import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/colltacts/get_contact_sort.dart';
import 'package:vialer/presentation/util/pigeon.dart';

void main() {
  test(
    'sorts by given name outside of iOS',
    () async {
      final sort = await GetContactSortUseCase()();

      expect(sort, same(defaultContactSort));
      expect(sort.orderBy, OrderBy.givenName);
    },
    skip: Platform.isIOS,
  );
}
