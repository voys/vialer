import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/user/brand.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/brand_provider/widget.dart';

import '../test_factory.dart';

/// Stores an inner context so tests can reach the brand, theme and
/// translations.
final contextKey = GlobalKey();

final navigatorKey = GlobalKey<NavigatorState>();

extension VialerWidgetTesting on WidgetTester {
  /// Pumps [widget] inside the app's brand, theme, localizations and a
  /// [ProviderScope]. Use this instead of [pumpWidget] for anything that
  /// reads the brand or shows translated text.
  Future<BuildContext> pumpLocalizedWidget(
    Widget widget, {
    Brand? brand,
    Locale locale = const Locale('en'),
    List<Override> overrides = const [],
    bool wrapInScaffold = true,
  }) async {
    await pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: BrandProvider(
          brand: brand ?? TestFactory.brand(),
          child: Builder(
            builder: (context) => MaterialApp(
              navigatorKey: navigatorKey,
              theme: context.brand.theme.themeData,
              locale: locale,
              localizationsDelegates: const [
                VialerLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: VialerLocalizations.locales.map(Locale.new),
              builder: (context, child) =>
                  // ignore: deprecated_member_use
                  MaterialUiCompatibilityBridge(child: child!),
              home: KeyedSubtree(
                key: contextKey,
                child: wrapInScaffold ? Scaffold(body: widget) : widget,
              ),
            ),
          ),
        ),
      ),
    );

    return contextKey.currentContext!;
  }
}
