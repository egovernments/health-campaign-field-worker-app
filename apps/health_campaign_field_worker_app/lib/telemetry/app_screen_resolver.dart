import 'package:digit_telemetry_service/digit_telemetry_service.dart';
import 'package:digit_flow_builder/flow_builder.dart';
import 'package:digit_flow_builder/router/flow_builder_routes.gm.dart';
import 'package:digit_forms_engine/router/forms_router.gm.dart';
import 'package:flutter/widgets.dart';
import 'package:survey_form/router/survey_form_router.gm.dart';

import '../router/app_router.dart';

/// Routes that only hold a nested router. The screens inside them are
/// reported by the nested router, so the wrapper itself is not a screen.
const _wrapperRoutes = {
  UnauthenticatedRouteWrapper.name,
  AuthenticatedRouteWrapper.name,
  SurveyFormWrapperRoute.name,
  PeerToPeerWrapperRoute.name,
};

/// Names this app's routes for telemetry ([TelemetryRouteObserver]).
///
/// Screens built from flow config are named from that config, so new screens
/// added in MDMS are tracked without code changes:
/// - flow-builder page: its flow name, e.g. `aefiOverview`; for a FORM flow,
///   plus the form page it opens on, e.g. `AEFI_CREATE/aefiLocation`
/// - form page: `<form>/<page>`, e.g. `AEFI_CREATE/aefiCaseDetails`
/// - form summary: `<form>/summary`, e.g. `AEFI_CREATE/summary`
/// - other pages: their route name; Home ends the current module
/// - full pages opened with `Navigator.push` (not through the router): the
///   name given in their `RouteSettings`, e.g. `FaceVerificationRoute`; an
///   unnamed one is not tracked
///
/// Flow and form screens carry their navigation params, so a module's
/// `analytics.screenContext` can send some of them (e.g. `purpose`).
/// Dialogs, popups and wrapper routes are ignored.
TelemetryRoute? resolveTelemetryRoute(Route<dynamic> route) {
  final settings = route.settings;
  if (settings is! AutoRoutePage) {
    // Pushed with Navigator.push. Only full pages count: dialogs and bottom
    // sheets are PopupRoutes, not PageRoutes, so they stay ignored.
    final name = settings.name;
    if (route is PageRoute && name != null && name.isNotEmpty) {
      return TelemetryRoute.screen(name);
    }
    return null;
  }
  final name = settings.name;
  if (name == HomeRoute.name) return const TelemetryRoute.home(HomeRoute.name);
  if (_wrapperRoutes.contains(name)) return null;

  final args = settings.routeData.args;
  if (args is FlowBuilderHomeRouteArgs) {
    final params = args.navigationParams ?? const <String, dynamic>{};
    final formPage = _openingFormPage(args.pageName, params['startPage']);
    return TelemetryRoute.screen(
      formPage == null ? args.pageName : '${args.pageName}/$formPage',
      isFlowScreen: true,
      params: params,
    );
  }
  if (args is FormsRenderRouteArgs) {
    final form = args.currentSchemaKey;
    // The summary page is opened with an empty page name.
    final page = args.isSummary ? 'summary' : args.pageName;
    final params = args.navigationParams ?? const <String, dynamic>{};
    return TelemetryRoute.screen(
      form.isEmpty ? page : (page.isEmpty ? form : '$form/$page'),
      isFlowScreen: true,
      params: params,
    );
  }

  return name == null ? null : TelemetryRoute.screen(name);
}

/// The page a FORM flow opens on, or null for other flows: the `startPage`
/// navigation param when the form has that page, otherwise the first page
/// (lowest `order`). Same rule as the flow builder's ScreenBuilder.
String? _openingFormPage(String flow, Object? startPage) {
  final config = FlowRegistry.getByName(flow);
  if (config == null || config['screenType'] != 'FORM') return null;
  final pages = (config['pages'] as List?)?.whereType<Map>().toList();
  if (pages == null || pages.isEmpty) return null;
  if (startPage is String &&
      startPage.isNotEmpty &&
      pages.any((p) => p['page']?.toString() == startPage)) {
    return startPage;
  }
  pages.sort((a, b) =>
      ((a['order'] as num?) ?? 0).compareTo((b['order'] as num?) ?? 0));
  return pages.first['page']?.toString();
}
