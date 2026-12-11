import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/user/brand.dart';
import '../resources/theme/brand_theme.dart';

extension BrandContext on BuildContext {
  Brand get brand => Provider.of<Brand>(this, listen: false);

  /// The brand's theme for the current brightness. Depends on [Theme], so
  /// widgets using it rebuild when the system switches between light and dark.
  BrandTheme get brandTheme => brand.themeFor(Theme.of(this).brightness);
}
