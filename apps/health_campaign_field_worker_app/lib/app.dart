import 'package:digit_crud_bloc/repositories/local/search_entity_repository.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/user_action.dart';
import 'package:digit_data_model/models/entities/attendance_log.dart';
import 'package:digit_data_model/models/entities/attendance_register.dart';
import 'package:digit_data_model/models/entities/face_auth_event.dart';
import 'package:digit_data_model/models/entities/hf_referral.dart';
import 'package:digit_dss/digit_dss.dart';
import 'package:digit_flow_builder/action_handler/action_handler.dart';
import 'package:digit_scanner/blocs/scanner.dart';
import 'package:digit_ui_components/services/location_bloc.dart';
import 'package:digit_flow_builder/flow_builder.dart'
    hide FlowBuilderContextUtilityExtensions;
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/digit_loader.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:isar/isar.dart';
import 'package:location/location.dart';
import 'package:survey_form/survey_form.dart';
import 'package:transit_post/data/repositories/local/user_action.dart';
import 'package:transit_post/data/repositories/remote/user_action.dart';

import 'blocs/app_initialization/app_initialization.dart';
import 'blocs/auth/auth.dart';
import 'blocs/error/error.dart';
import 'blocs/push_notification/push_notification.dart';
import 'blocs/localization/localization.dart';
import 'blocs/project/project.dart';
import 'blocs/root_detection/root_detection.dart';
import 'data/local_store/app_shared_preferences.dart';
import 'data/network_manager.dart';
import 'data/remote_client.dart';
import 'data/repositories/remote/bandwidth_check.dart';
import 'data/repositories/remote/localization.dart';
import 'data/repositories/remote/mdms.dart';
import 'data/repositories/remote/notification_token.dart';
import 'executors/stock_balance_executor.dart';
import 'executors/update_identifier_status_executor.dart';
import 'executors/navigate_to_downsync_executor.dart';
import 'executors/load_unique_id_pool_executor.dart';
import 'models/downsync/downsync.dart';
import 'router/app_navigator_observer.dart';
import 'router/app_router.dart';
import 'telemetry/telemetry_setup.dart';
import 'utils/environment_config.dart';
import 'utils/localization_delegates.dart';
import 'utils/utils.dart';
import 'widgets/network_manager_provider_wrapper.dart';

class MainApplication extends StatefulWidget {
  final Dio client;
  final AppRouter appRouter;
  final Isar isar;
  final LocalSqlDataStore sql;
  final TelemetrySetup telemetrySetup;

  const MainApplication({
    super.key,
    required this.isar,
    required this.client,
    required this.appRouter,
    required this.sql,
    required this.telemetrySetup,
  });

  @override
  State<StatefulWidget> createState() {
    return MainApplicationState();
  }
}

class MainApplicationState extends State<MainApplication>
    with WidgetsBindingObserver {
  @override
  void initState() {
    LocalizationParams().setModule('boundary', true);
    super.initState();
    requestDisableBatteryOptimization();

    // Register custom action executors
    ActionHandler.registry.register(
      'UPDATE_STOCK_BALANCE',
      StockBalanceExecutor(),
    );
    ActionHandler.registry.register(
      'UPDATE_IDENTIFIER_STATUS',
      UpdateIdentifierStatusExecutor(),
    );
    ActionHandler.registry.register(
      'NAVIGATE_TO_BENEFICIARY_ID_DOWN_SYNC',
      NavigateToBeneficiaryIdDownSyncExecutor(),
    );
    ActionHandler.registry.register(
      'LOAD_UNIQUE_ID_POOL',
      LoadUniqueIdPoolExecutor(),
    );

    // NB: the identityPayloadValidator for
    // JsonSchemaScannerBuilder's reject-at-scan is registered from
    // AuthenticatedPageWrapper.initState — the check needs access to
    // the logged-in user's mapped boundaries (BoundaryBloc.state.boundaryList),
    // which don't exist until after login. Registering here in
    // MainApplicationState.initState would either (a) read null, or
    // (b) pin to FlowBuilderSingleton().boundary which is just the
    // currently-selected leaf in the UI, not the user's actual
    // jurisdiction.
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<LocalSqlDataStore>.value(value: widget.sql),
        RepositoryProvider<Isar>.value(value: widget.isar),
        RepositoryProvider<SearchEntityRepository>(
          create: (context) => SearchEntityRepository(
            widget.sql,
            IndividualOpLogManager(widget.isar),

            /// todo: need to be changed to make is generic as this won't affect anything right now
          ),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => AppInitializationBloc(
              isar: widget.isar,
              telemetrySetup: widget.telemetrySetup,
              mdmsRepository: MdmsRepository(widget.client),
              dashboardRemoteRepository:
                  DashboardRemoteRepository(widget.client),
            )..add(const AppInitializationSetupEvent()),
          ),
          BlocProvider(
            create: (_) {
              return RootDetectionBloc()
                ..add(const RootDetectionLoadedEvent());
            },
          ),
        ],
        child: NetworkManagerProviderWrapper(
          isar: widget.isar,
          configuration: const NetworkManagerConfiguration(
            persistenceConfig: PersistenceConfiguration.offlineFirst,
          ),
          dio: widget.client,
          sql: widget.sql,
          child: MultiBlocProvider(
            providers: [
              // INFO : Need to add bloc of package Here
              BlocProvider(
                create: (_) => PushNotificationBloc(
                  notificationTokenRepository:
                      NotificationTokenRepository(widget.client),
                )..add(const PushNotificationEvent.initialize()),
                lazy: false,
              ),

              BlocProvider(
                create: (_) {
                  return LocationBloc(location: Location())
                    ..add(const LoadLocationEvent());
                },
                lazy: false,
              ),
              BlocProvider(
                create: (_) {
                  return DigitScannerBloc(
                    const DigitScannerState(),
                  );
                },
                lazy: false,
              ),
              BlocProvider(
                create: (context) {
                  return UserBloc(
                    const UserEmptyState(),
                    userRemoteRepository: context
                        .read<RemoteRepository<UserModel, UserSearchModel>>(),
                  );
                },
              ),
              BlocProvider(
                create: (ctx) => AuthBloc(
                  authRepository: ctx.read(),
                  mdmsRepository: MdmsRepository(widget.client),
                  individualRemoteRepository: ctx.read<
                      RemoteRepository<IndividualModel,
                          IndividualSearchModel>>(),
                )..add(
                    AuthAutoLoginEvent(
                      tenantId: envConfig.variables.tenantId,
                    ),
                  ),
              ),
              BlocProvider(
                create: (ctx) => BoundaryBloc(
                  const BoundaryState(),
                  boundaryRepository: ctx
                      .read<NetworkManager>()
                      .repository<BoundaryModel, BoundarySearchModel>(ctx),
                ),
              ),
            ],
            child: BlocBuilder<AppInitializationBloc, AppInitializationState>(
              builder: (context, appConfigState) {
                return BlocListener<AuthBloc, AuthState>(
                  listener: (context, authState) {
                    if (authState is AuthAuthenticatedState) {
                      context.read<PushNotificationBloc>().add(
                            PushNotificationEvent.login(
                              userId: authState.userModel.uuid,
                            ),
                          );
                    }
                  },
                  child: BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, authState) {
                      if (appConfigState is! AppInitialized) {
                        return MaterialApp(
                          debugShowCheckedModeBanner: false,
                          home: Scaffold(
                            body: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/icons/app_icon.png',
                                    width: 140,
                                    height: 140,
                                  ),
                                  const SizedBox(height: 24),
                                  DigitLoaders.inlineLoader(size: 48),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      final appConfig = appConfigState.appConfiguration;

                      final localizationModulesList =
                          appConfig.backendInterface;
                      // Default locale before the user picks one; keep in
                      // sync with getSelectedLanguage() in utils.dart.
                      final languagesList = appConfig.languages;
                      var firstLanguage;
                      firstLanguage = (languagesList != null &&
                              languagesList.isNotEmpty)
                          ? getDefaultLanguage(languagesList).value
                          : null;
                      final selectedLocale =
                          AppSharedPreferences().getSelectedLocale ??
                              firstLanguage;
                      LocalizationParams().setLocale(Locale(selectedLocale));
                      final languages = appConfig.languages;

                      return MultiBlocProvider(
                        providers: [
                          BlocProvider(
                            create: (localizationModulesList != null &&
                                    selectedLocale != null)
                                ? (context) => LocalizationBloc(
                                    const LocalizationState(),
                                    LocalizationRepository(
                                        widget.client, widget.sql),
                                    widget.sql)
                                  ..add(
                                    LocalizationEvent.onLoadLocalization(
                                      // Hierarchy-keyed boundary module is
                                      // deferred to post-project-selection;
                                      // pre-login load only fetches the
                                      // non-hierarchy modules.
                                      module: localizationModulesList.interfaces
                                          .where((element) =>
                                              element.type ==
                                                  Modules.localizationModule &&
                                              Constants.initialLocalizationModules
                                                  .contains(
                                                      element.name.toString()))
                                          .map((e) => e.name.toString())
                                          .join(','),
                                      tenantId: envConfig.variables.tenantId,
                                      locale: selectedLocale,
                                      path: Constants.localizationApiPath,
                                    ),
                                  )
                                : (context) => LocalizationBloc(
                                    const LocalizationState(),
                                    LocalizationRepository(
                                        widget.client, widget.sql),
                                    widget.sql),
                          ),
                          BlocProvider(
                            create: (ctx) => ProjectBloc(
                              bandwidthCheckRepository:
                                  BandwidthCheckRepository(
                                DioClient().dio,
                                bandwidthPath:
                                    envConfig.variables.checkBandwidthApiPath,
                              ),
                              mdmsRepository: MdmsRepository(widget.client),
                              dashboardRemoteRepository:
                                  DashboardRemoteRepository(widget.client),
                              facilityLocalRepository: ctx.read<
                                  LocalRepository<FacilityModel,
                                      FacilitySearchModel>>(),
                              facilityRemoteRepository: ctx.read<
                                  RemoteRepository<FacilityModel,
                                      FacilitySearchModel>>(),
                              projectFacilityLocalRepository: ctx.read<
                                  LocalRepository<ProjectFacilityModel,
                                      ProjectFacilitySearchModel>>(),
                              projectFacilityRemoteRepository: ctx.read<
                                  RemoteRepository<ProjectFacilityModel,
                                      ProjectFacilitySearchModel>>(),
                              projectLocalRepository: ctx.read<
                                  LocalRepository<ProjectModel,
                                      ProjectSearchModel>>(),
                              projectStaffLocalRepository: ctx.read<
                                  LocalRepository<ProjectStaffModel,
                                      ProjectStaffSearchModel>>(),
                              projectStaffRemoteRepository: ctx.read<
                                  RemoteRepository<ProjectStaffModel,
                                      ProjectStaffSearchModel>>(),
                              projectRemoteRepository: ctx.read<
                                  RemoteRepository<ProjectModel,
                                      ProjectSearchModel>>(),
                              serviceDefinitionRemoteRepository: ctx.read<
                                  RemoteRepository<ServiceDefinitionModel,
                                      ServiceDefinitionSearchModel>>(),
                              isar: widget.isar,
                              serviceDefinitionLocalRepository: ctx.read<
                                  LocalRepository<ServiceDefinitionModel,
                                      ServiceDefinitionSearchModel>>(),
                              boundaryRemoteRepository: ctx.read<
                                  RemoteRepository<BoundaryModel,
                                      BoundarySearchModel>>(),
                              boundaryLocalRepository: ctx.read<
                                  LocalRepository<BoundaryModel,
                                      BoundarySearchModel>>(),
                              productVariantLocalRepository: ctx.read<
                                  LocalRepository<ProductVariantModel,
                                      ProductVariantSearchModel>>(),
                              productVariantRemoteRepository: ctx.read<
                                  RemoteRepository<ProductVariantModel,
                                      ProductVariantSearchModel>>(),
                              projectResourceLocalRepository: ctx.read<
                                  LocalRepository<ProjectResourceModel,
                                      ProjectResourceSearchModel>>(),
                              projectResourceRemoteRepository: ctx.read<
                                  RemoteRepository<ProjectResourceModel,
                                      ProjectResourceSearchModel>>(),
                              attendanceLocalRepository: ctx.read<
                                  LocalRepository<AttendanceRegisterModel,
                                      AttendanceRegisterSearchModel>>(),
                              attendanceRemoteRepository: ctx.read<
                                  RemoteRepository<AttendanceRegisterModel,
                                      AttendanceRegisterSearchModel>>(),
                              individualLocalRepository: ctx.read<
                                  LocalRepository<IndividualModel,
                                      IndividualSearchModel>>(),
                              individualRemoteRepository: ctx.read<
                                  RemoteRepository<IndividualModel,
                                      IndividualSearchModel>>(),
                              attendanceLogLocalRepository: ctx.read<
                                  LocalRepository<AttendanceLogModel,
                                      AttendanceLogSearchModel>>(),
                              attendanceLogRemoteRepository: ctx.read<
                                  RemoteRepository<AttendanceLogModel,
                                      AttendanceLogSearchModel>>(),
                              downSyncLocalRepository: ctx.read<
                                  LocalRepository<DownsyncModel,
                                      DownsyncSearchModel>>(),
                              stockLocalRepository: ctx.read<
                                  LocalRepository<StockModel,
                                      StockSearchModel>>(),
                              stockRemoteRepository: ctx.read<
                                  RemoteRepository<StockModel,
                                      StockSearchModel>>(),
                              userActionLocalRepository:
                                  ctx.read<UserActionLocalRepository>(),
                              userActionRemoteRepository:
                                  ctx.read<UserActionRemoteRepository>(),
                              userLocationRemoteRepository: (() {
                                try {
                                  return ctx.read<
                                      RemoteRepository<UserActionModel,
                                          UserActionSearchModel>>();
                                } catch (_) {
                                  return null;
                                }
                              }()),
                              faceAuthEventRemoteRepository: (() {
                                try {
                                  return ctx.read<
                                      RemoteRepository<FaceAuthEventModel,
                                          FaceAuthEventSearchModel>>();
                                } catch (_) {
                                  return null;
                                }
                              }()),
                              faceAuthEventLocalRepository: (() {
                                try {
                                  return ctx.read<
                                      LocalRepository<FaceAuthEventModel,
                                          FaceAuthEventSearchModel>>();
                                } catch (_) {
                                  return null;
                                }
                              }()),
                              hfReferralRemoteRepository: (() {
                                try {
                                  return ctx.read<
                                      RemoteRepository<HFReferralModel,
                                          HFReferralSearchModel>>();
                                } catch (_) {
                                  return null;
                                }
                              }()),
                              hfReferralLocalRepository: (() {
                                try {
                                  return ctx.read<
                                      LocalRepository<HFReferralModel,
                                          HFReferralSearchModel>>();
                                } catch (_) {
                                  return null;
                                }
                              }()),
                              context: context,
                            ),
                          ),
                          BlocProvider(
                              create: (ctx) => DashboardBloc(
                                    const DashboardState.initialState(),
                                    isar: widget.isar,
                                    dashboardRemoteRepo:
                                        DashboardRemoteRepository(
                                            widget.client),
                                    attendanceDataRepository:
                                        context.repository<
                                            AttendanceRegisterModel,
                                            AttendanceRegisterSearchModel>(),
                                    individualDataRepository:
                                        context.repository<IndividualModel,
                                            IndividualSearchModel>(),
                                  )),
                          BlocProvider(
                            create: (context) => FacilityBloc(
                              facilityDataRepository: context.repository<
                                  FacilityModel, FacilitySearchModel>(),
                              projectFacilityDataRepository: context.repository<
                                  ProjectFacilityModel,
                                  ProjectFacilitySearchModel>(),
                            ),
                          ),
                          BlocProvider(
                            create: (context) => ProductVariantBloc(
                              const ProductVariantEmptyState(),
                              context.repository<ProductVariantModel,
                                  ProductVariantSearchModel>(),
                              context.repository<ProjectResourceModel,
                                  ProjectResourceSearchModel>(),
                            ),
                          ),
                          BlocProvider(
                            create: (context) => ProjectFacilityBloc(
                              const ProjectFacilityState.loading(),
                              projectFacilityDataRepository: context.repository<
                                  ProjectFacilityModel,
                                  ProjectFacilitySearchModel>(),
                            ),
                          ),
                          BlocProvider(
                            create: (_) => ErrorBloc(),
                          ),
                        ],
                        child: BlocBuilder<ErrorBloc, ErrorState>(
                            builder: (context, errorState) {
                          return BlocBuilder<LocalizationBloc,
                              LocalizationState>(
                            builder: (context, langState) {
                              final selectedLocale =
                                  AppSharedPreferences().getSelectedLocale ??
                                      firstLanguage;

                              return MaterialApp.router(
                                debugShowCheckedModeBanner: false,
                                builder: (context, child) {
                                  // Wrap the entire app in a global logout
                                  // loader listener. This has to live in a
                                  // context that sits BELOW MaterialApp (so
                                  // MaterialLocalizations + Navigator are in
                                  // scope for `showDialog` / `Navigator.of`).
                                  // Handling this at the outer BlocListener
                                  // above MaterialApp threw
                                  // `No MaterialLocalizations found`.
                                  final wrapped = _LogoutLoaderListener(
                                    child: child ?? const SizedBox.shrink(),
                                  );

                                  final env = envConfig.variables.envType;
                                  if (env == EnvType.prod) {
                                    return wrapped;
                                  }

                                  return FlowDebugOverlay(
                                    child: Banner(
                                      message:
                                          envConfig.variables.envType.name,
                                      location: BannerLocation.topEnd,
                                      color: () {
                                        switch (envConfig.variables.envType) {
                                          case EnvType.uat || EnvType.demo:
                                            return Colors.green;
                                          case EnvType.qa:
                                            return Colors.pink;
                                          default:
                                            return Colors.red;
                                        }
                                      }(),
                                      child: wrapped,
                                    ),
                                  );
                                },
                                supportedLocales: languages != null
                                    ? languages.map((e) {
                                        final results = e.value.split('_');

                                        return results.isNotEmpty
                                            ? Locale(
                                                results.first, results.last)
                                            : firstLanguage;
                                      })
                                    : [firstLanguage],
                                localizationsDelegates:
                                    getAppLocalizationDelegates(
                                  sql: widget.sql,
                                  appConfig: appConfig,
                                  selectedLocale: Locale(
                                    selectedLocale!.split("_").first,
                                    selectedLocale.split("_").last,
                                  ),
                                ),
                                locale: languages != null
                                    ? Locale(
                                        selectedLocale!.split("_").first,
                                        selectedLocale.split("_").last,
                                      )
                                    : firstLanguage,
                                theme:
                                    DigitExtendedTheme.instance.getLightTheme(),
                                routeInformationParser:
                                    widget.appRouter.defaultRouteParser(),
                                scaffoldMessengerKey: scaffoldMessengerKey,
                                routerDelegate: AutoRouterDelegate.declarative(
                                  widget.appRouter,
                                  // Nested routers inherit these observers.
                                  navigatorObservers: () => [
                                    AppRouterObserver(),
                                    widget.telemetrySetup.routeObserver(),
                                  ],
                                  routes: (handler) => authState.maybeWhen(
                                    orElse: () => [
                                      const UnauthenticatedRouteWrapper(),
                                    ],
                                    authenticated: (_, __, ___, ____, _____) =>
                                        [
                                      AuthenticatedRouteWrapper(),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        }),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders a global loading overlay directly in the widget tree while the
/// auth bloc is in `AuthLoggingOutState`. Sits inside `MaterialApp.router`'s
/// `builder`, which is above the app-level `Navigator` — so we can't use
/// `showDialog` / `Navigator.of` from here. Instead we stack a barrier
/// widget over `child`, which needs no Navigator context and is torn down
/// automatically the moment the bloc leaves the `loggingOut` state.
class _LogoutLoaderListener extends StatelessWidget {
  final Widget child;
  const _LogoutLoaderListener({required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (prev, curr) =>
          (curr is AuthLoggingOutState) != (prev is AuthLoggingOutState),
      builder: (context, authState) {
        final showLoader = authState is AuthLoggingOutState;
        return Stack(
          children: [
            child,
            if (showLoader)
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0x99000000),
                  child: Center(
                    child: DigitLoaders.inlineLoader(size: 80),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
