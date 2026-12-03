import 'package:auto_route/auto_route.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/data_model.init.dart' as data_model_mappers;
import 'package:digit_forms_engine/forms_engine.dart';
import 'package:digit_scanner/blocs/scanner.dart';
import 'package:digit_ui_components/services/location_bloc.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:location/location.dart';
import 'package:transit_post/data/repositories/local/user_action.dart';

import 'package:hcm_custom_widgets/hcm_custom_widgets.dart';
import 'package:flow_preview/src/shell/app_shell.dart';
import 'package:flow_preview/src/flows/app_actions/app_actions.dart';
import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/embed/embed.dart';
import 'package:flow_preview/src/core/localization.dart';
import 'package:flow_preview/src/shell/phone_frame.dart';
import 'package:flow_preview/src/core/platform/preview_location.dart';
import 'package:flow_preview/src/data/repositories.dart';
import 'package:flow_preview/src/shell/router.dart';
import 'package:flow_preview/src/messages/messages_loader.dart';
import 'package:flow_preview/src/core/session.dart';
import 'package:flow_preview/src/sync/upload/oplog_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Register digit_data_model's JSON mappers, as the app does at start-up
  // (initializeAllMappers in apps/health_campaign_field_worker_app/lib/utils/
  // utils.dart). Without this, transformers fail on nested types such as
  // HouseholdAdditionalFields and save nothing.
  data_model_mappers.initializeMappers();
  PreviewSession.apply();
  registerAppActions();
  // The app's custom form components, from the shared package, with the
  // stock balances from the local UserAction table, as the app sets it.
  HcmCustomWidgets.userActionRepository =
      (context) => context.read<UserActionLocalRepository>();
  registerHcmCustomComponents();
  final sql = LocalSqlDataStore();
  // The oplog (what sync will upload) is kept in the same database, so it
  // survives reloads like the records do.
  try {
    OpLogManager.webStore = SqlOpLogStore(sql);
    await OpLogManager.loadWebEntries();
  } catch (e) {
    debugPrint('Preview: could not load the oplog: $e');
  }
  try {
    await seedUniqueIdPool(sql);
  } catch (e) {
    debugPrint('Preview: could not seed the beneficiary ID pool: $e');
  }
  // On a DIGIT domain, the environment's tenant and locale, for browsers
  // with no campaign console session.
  await MessageServerSettings.loadConsoleConfig();
  // The session of an earlier visit (also offline), as the app keeps its
  // login across restarts.
  final account = DigitAccount()..sql = sql;
  await account.restoreSession();
  runApp(FlowPreviewApp(sql: sql, account: account));
}

class FlowPreviewApp extends StatefulWidget {
  final LocalSqlDataStore sql;
  final DigitAccount account;

  const FlowPreviewApp({super.key, required this.sql, required this.account});

  @override
  State<FlowPreviewApp> createState() => _FlowPreviewAppState();
}

class _FlowPreviewAppState extends State<FlowPreviewApp> {
  final _router = PreviewRouter();

  /// Built once: MaterialApp is rebuilt whenever messages arrive, and a new
  /// config each time would re-apply the start page over where the user is.
  late final _routerConfig = _router.config(deepLinkBuilder: _startLink);
  final _messages = PreviewMessages();
  late final DigitAccount _account = widget.account;

  @override
  void initState() {
    super.initState();
    // Restored session: load the app's labels (from the cache when offline).
    if (_account.signedIn && !isEmbedded) {
      loadShellMessagesInto(_messages);
      _loadBoundaryMessages();
      // The role's home items, refreshed when online (the saved ones are
      // used meanwhile, and offline).
      _account.loadRoleActions();
      // Fresh configs (and their messages) when online; the saved ones
      // otherwise.
      if (_account.project != null) {
        _account.loadProjectConfigs(keepOnError: true);
      }
    }
    if (isEmbedded) {
      EmbedController.instance
          .start(router: _router, account: _account, messages: _messages);
    }
  }

  /// Where the app opens. As the app after a restart: a signed-in user starts
  /// at project selection (the app's authenticated initial route), never at
  /// the language or login screens, whatever page the URL was left on. The
  /// console embed and the developer tools keep their own start.
  DeepLink _startLink(PlatformDeepLink link) {
    final q = Uri.base.queryParameters;
    final tools = q.containsKey('config') || q['tools'] == '1';
    if (_account.signedIn && !isEmbedded && !tools) {
      return const DeepLink([AppProjectsRoute()]);
    }
    return link;
  }

  /// Boundary names (hcm-boundary-<hierarchy>), shown before a module opens.
  Future<void> _loadBoundaryMessages() async {
    final hierarchy = _account.project?.additionalDetails?.hierarchyType ??
        _account.hierarchyType;
    if (hierarchy == null) return;
    try {
      final s = await MessageServerSettings.load();
      _messages.addAll(await fetchMessages(
        host: s.host,
        tenantId: _account.tenantId ?? s.tenant,
        locale: s.locale,
        modules: 'hcm-boundary-${hierarchy.toLowerCase()}',
      ));
    } catch (e) {
      debugPrint('Preview: could not load boundary names: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<LocalSqlDataStore>.value(value: widget.sql),
        RepositoryProvider<PreviewMessages>.value(value: _messages),
        RepositoryProvider<DigitAccount>.value(value: _account),
      ],
      child: PreviewRepositories(
        sql: widget.sql,
        // Same app-wide blocs the field worker app provides
        // (apps/health_campaign_field_worker_app/lib/app.dart, authenticated.dart).
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => LocationBloc(
                // The device's real GPS (browser geolocation), as the app.
                // `?gps=fake` gives a fixed sample position instead, for
                // trying GPS fields on a desktop without a location.
                location: Uri.base.queryParameters['gps'] == 'fake'
                    ? PreviewLocation()
                    : Location(),
              ),
            ),
            BlocProvider(
                create: (_) => DigitScannerBloc(const DigitScannerState())),
            BlocProvider(create: (_) => FormsBloc()),
            // Used by the custom components (resourceCard, referral and
            // stock facility pickers), as in the app (lib/app.dart).
            BlocProvider(
              create: (context) => ProductVariantBloc(
                const ProductVariantEmptyState(),
                context.read<
                    LocalRepository<ProductVariantModel,
                        ProductVariantSearchModel>>(),
                context.read<
                    LocalRepository<ProjectResourceModel,
                        ProjectResourceSearchModel>>(),
              ),
            ),
            BlocProvider(
              create: (context) => ProjectFacilityBloc(
                const ProjectFacilityState.loading(),
                projectFacilityDataRepository: context.read<
                    LocalRepository<ProjectFacilityModel,
                        ProjectFacilitySearchModel>>(),
              ),
            ),
          ],
          child: ValueListenableBuilder<List<PreviewMessage>>(
            valueListenable: _messages,
            builder: (context, messages, _) => MaterialApp.router(
              title: 'HCM Field Worker',
              debugShowCheckedModeBanner: false,
              theme: DigitExtendedTheme.instance.getLightTheme(),
              locale: previewLocale,
              supportedLocales: const [previewLocale],
              localizationsDelegates: previewLocalizationDelegates(messages),
              routerConfig: _routerConfig,
              builder: (context, child) =>
                  PhoneFrame(child: AppShell(router: _router, child: child!)),
            ),
          ),
        ),
      ),
    );
  }
}
