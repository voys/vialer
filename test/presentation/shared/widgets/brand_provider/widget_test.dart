import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:vialer/data/models/user/brand.dart';
import 'package:vialer/presentation/shared/widgets/brand_provider/widget.dart';

import '../../../../test_factory.dart';

void main() {
  testWidgets('provides the given brand to its child', (tester) async {
    final brand = TestFactory.brand();
    late Brand provided;

    await tester.pumpWidget(
      BrandProvider(
        brand: brand,
        child: Builder(
          builder: (context) {
            provided = context.read<Brand>();
            return const SizedBox();
          },
        ),
      ),
    );

    expect(provided, brand);
  });
}
