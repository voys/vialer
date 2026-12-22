import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/events/colleague_list_did_change.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/business_availability/controllers/temporary_redirect/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/colleagues/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/contacts/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/shared_contacts/cubit.dart';
import 'package:vialer/presentation/features/onboarding/controllers/mobile_number/country_field/cubit.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/controllers/connectivity_checker/cubit.dart';
import 'package:vialer/presentation/shared/controllers/user_availability_status_builder/cubit.dart';
import 'package:vialer/presentation/shared/widgets/brand_provider/widget.dart';

import '../demo_data.dart';
import 'fakes.dart';

/// The app around [home], as `App` in `lib/presentation/main.dart` builds it,
/// in [locale] and with the demo state instead of the live one.
class DemoApp extends StatefulWidget {
  const DemoApp({
    required this.locale,
    required this.home,
    this.callerState = const CanCall(),
    this.availability = DemoData.availability,
    this.temporaryRedirect,
    this.arguments,
    this.permissions = const {},
    this.connectivity = ConnectivityType.wifi,
    super.key,
  });

  final Locale locale;
  final Widget home;
  final CallerState callerState;
  final UserAvailabilityStatus availability;

  /// Where the company's calls go for now, instead of where they normally do.
  final TemporaryRedirect? temporaryRedirect;

  /// What [home] is opened with, as when it is pushed as a named route.
  final Object? arguments;

  /// The permissions that aren't simply granted.
  final Map<Permission, PermissionStatus> permissions;

  final ConnectivityType connectivity;

  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  @override
  void initState() {
    super.initState();
    DemoPermissionRepository.exceptions = widget.permissions;
    DemoConnectivityRepository.type = widget.connectivity;
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: BrandProvider(
      child: Builder(
        builder: (context) => MultiBlocProvider(
          // What GlobalBlocProvider and MainPage provide, each created up front
          // so its data has loaded by the time the image is taken.
          providers: [
            BlocProvider<CallerCubit>(
              create: (_) => DemoCallerCubit(widget.callerState),
            ),
            BlocProvider<ConnectivityCheckerCubit>(
              lazy: false,
              create: (_) => ConnectivityCheckerCubit(),
            ),
            BlocProvider<TemporaryRedirectCubit>(
              lazy: false,
              create: (_) {
                final cubit = TemporaryRedirectCubit();

                // As the app hears of it once the user is refreshed.
                dependencyLocator<EventBus>().broadcast(
                  TemporaryRedirectDidChangeEvent(
                    current: widget.temporaryRedirect,
                  ),
                );

                return cubit;
              },
            ),
            BlocProvider<SharedContactsCubit>(
              lazy: false,
              create: (context) =>
                  SharedContactsCubit(context.read<CallerCubit>()),
            ),
            BlocProvider<ContactsCubit>(
              lazy: false,
              create: (context) => ContactsCubit(context.read<CallerCubit>()),
            ),
            BlocProvider<SettingsCubit>(
              lazy: false,
              create: (_) => SettingsCubit(),
            ),
            BlocProvider<UserAvailabilityStatusCubit>(
              lazy: false,
              create: (context) {
                final cubit = UserAvailabilityStatusCubit(
                  context.read<SettingsCubit>(),
                );
                // As the websocket reports it.
                unawaited(cubit.check(availability: widget.availability));
                return cubit;
              },
            ),
            BlocProvider<ColleaguesCubit>(
              lazy: false,
              create: (context) {
                final cubit = ColleaguesCubit(context.read<CallerCubit>());

                // As the websocket delivers them in the app.
                dependencyLocator<EventBus>().broadcast(
                  ColleagueListDidChangeEvent(DemoData.colleagues),
                );

                return cubit;
              },
            ),
            BlocProvider<CountriesCubit>(
              lazy: false,
              create: (_) => CountriesCubit(),
            ),
            BlocProvider<ColltactsTabsCubit>(
              lazy: false,
              create: (context) => ColltactsTabsCubit(
                context.read<ContactsCubit>(),
                context.read<ColleaguesCubit>(),
                context.read<SharedContactsCubit>(),
              ),
            ),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: _withSystemFontInAppBar(context.brand.theme.themeData),
            darkTheme: _withSystemFontInAppBar(
              context.brand.darkTheme.themeData,
            ),
            locale: widget.locale,
            supportedLocales: [widget.locale],
            localizationsDelegates: const [
              VialerLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            onGenerateRoute: (settings) => MaterialPageRoute(
              settings: RouteSettings(
                name: settings.name,
                arguments: widget.arguments,
              ),
              builder: (_) => widget.home,
            ),
            // ignore: deprecated_member_use, the app itself still needs it.
            builder: (_, child) => MaterialUiCompatibilityBridge(child: child!),
          ),
        ),
      ),
    ),
  );
}

/// The app bar's title style names no font, which a device draws in its
/// system font but `flutter test` in boxes. This names the system font as the
/// platform's typography does.
ThemeData _withSystemFontInAppBar(ThemeData theme) => theme.copyWith(
  appBarTheme: theme.appBarTheme.copyWith(
    titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
      fontFamily: theme.textTheme.titleLarge?.fontFamily,
    ),
  ),
);
