// The app's home screen (lib/pages/home.dart, widgets/home/home_item_card.dart).
import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:drift_db_viewer/drift_db_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/flows/config_loader.dart';
import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/embed/embed.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/shell/router.dart';
import 'package:flow_preview/src/sync/upload/sync_ui.dart';
import 'package:flow_preview/src/sync/downsync/stock_downsync.dart';
import 'package:flow_preview/src/app/home/stock_balance_card.dart';
import 'package:flow_preview/src/sync/downsync/stock_download_dialogs.dart';
import 'package:hcm_custom_widgets/hcm_custom_widgets.dart';
import 'package:digit_flow_builder/utils/utils.dart';
import 'package:flow_preview/src/core/session.dart';
import 'package:flow_preview/src/app/app.dart';

const _previewVersion = 'preview';

/// Icon and label the app's home screen uses for each module
/// (apps/health_campaign_field_worker_app/lib/pages/home.dart). Modules the
/// app doesn't map get a generic tile with HOME_<NAME>_LABEL.
const Map<String, (IconData, String)> _moduleTiles = {
  'REGISTRATION': (Icons.all_inbox, 'HOME_BENEFICIARY_LABEL'),
  'MISSEDCHILDREN': (Icons.child_care, 'HOME_POLIO_MISSED_CHILDREN_LABEL'),
  'CLOSEHOUSEHOLD': (Icons.home, 'HOME_CLOSE_HOUSEHOLD_LABEL'),
  'CLOSEDHOUSEHOLD': (Icons.home, 'HOME_CLOSE_HOUSEHOLD_LABEL'),
  'COMPLAINTS': (Icons.announcement, 'HOME_FILE_COMPLAINT'),
  'LQA': (Icons.checklist, 'HOME_POLIO_LQA_DATA_COLLECTION_LABEL'),
  'INSIDEMONITORING': (Icons.home_work, 'HOME_POLIO_INSIDE_MONITORING_LABEL'),
  'STOCK': (Icons.store_mall_directory, 'HOME_MANAGE_STOCK_LABEL'),
  'INVENTORY': (Icons.store_mall_directory, 'HOME_MANAGE_STOCK_LABEL'),
  'STOCKRECONCILIATION': (Icons.menu_book, 'HOME_STOCK_RECONCILIATION_LABEL'),
  'STOCKREPORTS': (Icons.announcement, 'HOME_VIEW_REPORTS_LABEL'),
  'INVENTORYREPORTS': (Icons.announcement, 'HOME_VIEW_REPORTS_LABEL'),
  'HFREFERRAL': (
    Icons.supervised_user_circle_rounded,
    'HOME_BENEFICIARY_REFERRAL_LABEL'
  ),
  'ATTENDANCE': (Icons.fingerprint_outlined, 'HOME_MANAGE_ATTENDANCE_LABEL'),
};

/// The signed-in user and project into the flow builder, which the home
/// cards read them from (the app sets it at login and project selection).
void _applySession(DigitAccount account) {
  final project = account.project!;
  if (FlowBuilderSingleton().selectedProject?.id != project.id ||
      FlowBuilderSingleton().loggedInUserUuid != account.userUuid) {
    applySignedInSession(
      tenantId: account.tenantId ?? PreviewSession.tenantId,
      userUuid: account.userUuid!,
      user: account.user,
      roles: account.roles,
      project: project,
      boundary: account.boundary,
    );
  }
}

/// The app's stock balance card, with the session applied first.
class _HomeStockBalance extends StatelessWidget {
  const _HomeStockBalance({super.key});

  @override
  Widget build(BuildContext context) {
    _applySession(context.read<DigitAccount>());
    return const StockBalanceCard();
  }
}

/// The home tile (icon, label key) for a module config.
(IconData, String) _tileFor(Map<String, dynamic> config) {
  final name = (config['name'] ?? '').toString().toUpperCase();
  return _moduleTiles[name] ?? (Icons.apps, 'HOME_${name}_LABEL');
}

/// Configs that are not tiles of their own: app pages, and HOUSEHOLDSTRATEGY,
/// which the polio "Enumeration & Immunisation" card opens.
const _notHomeModules = {'PERMISSIONHANDLER', 'HOUSEHOLDSTRATEGY'};

/// Same layout as the app's HomePage: header, a grid of module tiles and
/// "Powered by DIGIT".
class AppHomePage extends StatelessWidget {
  const AppHomePage({super.key});

  /// A tile for a module config (no role actions known).
  Widget _configTile(BuildContext context, Map<String, dynamic> c) {
    final name = (c['name'] ?? '').toString();
    final tile = _tileFor(c);
    final label = tr(context, tile.$2);
    return _HomeItemCard(
      icon: tile.$1,
      // Unknown label key: show the module name instead.
      label: label == tile.$2 && !_moduleTiles.containsKey(name.toUpperCase())
          ? name
          : label,
      onPressed: () => _open(context, c),
    );
  }

  /// The app's home cards (pages/home.dart _getItems: homeItemsMap in the
  /// order of homeItemsLabel), kept when the label is one of the role's
  /// actions; DB always. Module cards open the project's config for the
  /// app's schema key. App pages the preview does not have still show, as
  /// in the app, and say so when tapped.
  List<Widget> _roleActionCards(BuildContext context, DigitAccount account,
      List<Map<String, dynamic>> configs, bool isPolio) {
    // The first of [names] the project has, in that order.
    Map<String, dynamic>? configFor(List<String> names) => names
        .map((n) => configs
            .where((c) => '${c['name']}'.toUpperCase() == n)
            .firstOrNull)
        .nonNulls
        .firstOrNull;
    Widget module(IconData icon, String label, List<String> names) {
      final c = configFor(names);
      return _HomeItemCard(
        icon: icon,
        label: tr(context, label),
        onPressed: c == null
            ? () => showPreviewToast(
                context, 'No ${names.first} config for this project.')
            : () => _open(context, c),
      );
    }

    Widget appOnly(IconData icon, String label) => _HomeItemCard(
          icon: icon,
          label: tr(context, label),
          onPressed: () => showPreviewToast(
              context, '${tr(context, label)}: not in the preview.',
              error: false),
        );

    // (action label, card). Null card: not on this campaign's home.
    final cards = <(String, Widget? Function())>[
      (
        'HOME_BENEFICIARY_LABEL',
        () => module(
            isPolio ? Icons.vaccines : Icons.all_inbox,
            isPolio
                ? 'HOME_POLIO_REGISTRATION_LABEL'
                : 'HOME_BENEFICIARY_LABEL',
            // Polio ("Enumeration & Immunisation") runs the
            // HOUSEHOLDSTRATEGY flow, as the app's outside_household branch
            // does; polio projects have no REGISTRATION config.
            isPolio
                ? const ['HOUSEHOLDSTRATEGY', 'REGISTRATION']
                : const ['REGISTRATION']),
      ),
      (
        'HOME_TRANSIT_POST_LABEL',
        // The outside-household vaccination flow (transit posts and other
        // places outside households), as the app's outside_household branch
        // opens it; without that config, an app-only page.
        () => configFor(const ['OUTSIDEHOUSEHOLD']) != null
            ? module(Icons.local_shipping_outlined, 'HOME_TRANSIT_POST_LABEL',
                const ['OUTSIDEHOUSEHOLD'])
            : appOnly(
                Icons.local_shipping_outlined, 'HOME_TRANSIT_POST_LABEL'),
      ),
      (
        'HOME_CLOSE_HOUSEHOLD_LABEL',
        () => module(
            isPolio ? Icons.child_care : Icons.home,
            isPolio
                ? 'HOME_POLIO_MISSED_CHILDREN_LABEL'
                : 'HOME_CLOSE_HOUSEHOLD_LABEL',
            const ['CLOSEHOUSEHOLD', 'CLOSEDHOUSEHOLD', 'MISSEDCHILDREN']),
      ),
      (
        'HOME_POLIO_LQA_DATA_COLLECTION_LABEL',
        () => isPolio
            ? module(Icons.checklist, 'HOME_POLIO_LQA_DATA_COLLECTION_LABEL',
                const ['LQA'])
            : null,
      ),
      (
        'HOME_POLIO_INSIDE_MONITORING_LABEL',
        () => isPolio
            ? module(Icons.home_work, 'HOME_POLIO_INSIDE_MONITORING_LABEL',
                const ['INSIDEMONITORING'])
            : null,
      ),
      (
        'HOME_MANAGE_STOCK_LABEL',
        () => module(Icons.store_mall_directory, 'HOME_MANAGE_STOCK_LABEL',
            isPolio ? const ['STOCK'] : const ['INVENTORY', 'STOCK']),
      ),
      (
        'HOME_STOCK_RECONCILIATION_LABEL',
        () => isPolio
            ? null
            : module(Icons.menu_book, 'HOME_STOCK_RECONCILIATION_LABEL',
                const ['STOCKRECONCILIATION']),
      ),
      (
        'MY_CHECK_LIST_LABEL',
        () => appOnly(Icons.checklist, 'MY_CHECK_LIST_LABEL'),
      ),
      (
        'HOME_FILE_COMPLAINT',
        () => module(
            Icons.announcement, 'HOME_FILE_COMPLAINT', const ['COMPLAINTS']),
      ),
      (
        'HOME_SYNC_DATA_LABEL',
        () => _HomeItemCard(
              icon: Icons.sync_alt,
              label: tr(context, 'HOME_SYNC_DATA_LABEL'),
              onPressed: () => runManualSync(context),
            ),
      ),
      (
        'HOME_VIEW_REPORTS_LABEL',
        () => isPolio
            ? null
            : module(Icons.announcement, 'HOME_VIEW_REPORTS_LABEL',
                const ['STOCKREPORTS', 'INVENTORYREPORTS']),
      ),
      (
        'HOME_BENEFICIARY_REFERRAL_LABEL',
        () => module(Icons.supervised_user_circle_rounded,
            'HOME_BENEFICIARY_REFERRAL_LABEL', const ['HFREFERRAL']),
      ),
      (
        'HOME_MANAGE_ATTENDANCE_LABEL',
        () => module(Icons.fingerprint_outlined, 'HOME_MANAGE_ATTENDANCE_LABEL',
            const ['ATTENDANCE']),
      ),
      (
        'HOME_DASHBOARD_LABEL',
        () => appOnly(Icons.bar_chart_sharp, 'HOME_DASHBOARD_LABEL'),
      ),
      (
        'HOME_BENEFICIARY_ID_LABEL',
        () => _HomeItemCard(
              icon: Icons.account_box,
              label: tr(context, 'HOME_BENEFICIARY_ID_LABEL'),
              onPressed: () =>
                  context.router.push(const AppBeneficiaryIdRoute()),
            ),
      ),
      (
        'HOME_DATA_SHARE_LABEL',
        () => appOnly(Icons.send, 'HOME_DATA_SHARE_LABEL'),
      ),
      (
        'HOME_STOCK_SYNC_DATA_LABEL',
        () => isPolio
            ? null
            : _HomeItemCard(
                icon: Icons.sync_alt,
                label: tr(context, 'HOME_STOCK_SYNC_DATA_LABEL'),
                onPressed: () => runStockDownload(context),
              ),
      ),
      (
        'HOME_DB_LABEL',
        () => _HomeItemCard(
              icon: Icons.table_chart,
              label: tr(context, 'HOME_DB_LABEL'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      DriftDbViewer(context.read<LocalSqlDataStore>()),
                ),
              ),
            ),
      ),
    ];
    return [
      for (final (label, build) in cards)
        if (label == 'HOME_DB_LABEL' || account.allows(label)) build(),
    ].whereType<Widget>().toList();
  }

  /// Like the app: a tile first asks to confirm the current boundary
  /// (CurrentBoundaryPage), which then opens the module.
  Future<void> _open(BuildContext context, Map<String, dynamic> config) async {
    final PreviewModule module;
    try {
      module = parseConfig(jsonEncode(config));
    } on ConfigError catch (e) {
      showPreviewToast(context, e.message);
      return;
    }
    pendingModule = module;
    context.router.push(const AppCurrentBoundaryRoute());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    final account = context.read<DigitAccount>();
    final width = MediaQuery.of(context).size.width;
    // Opened at #/home without a session (e.g. after signing out in another
    // tab): start from the language screen, as the app would.
    if (!account.signedIn && !isEmbedded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.router.replaceAll([const AppLanguageRoute()]);
        }
      });
    }
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        // Every usable config, for the role cards to pick from; the tiles
        // shown when there are no role actions leave out the non-home ones.
        final moduleConfigs = account.homeConfigs
            .where((c) =>
                c['disabled'] != true &&
                c['flows'] is List &&
                (c['flows'] as List).isNotEmpty)
            .toList();
        final configs = moduleConfigs
            .where((c) => !_notHomeModules.contains(c['name']))
            .toList();
        // After the modules, in the app's order: Sync data, Beneficiary ID
        // (download), Stock sync data (for the roles the app downloads stock
        // for) and DB (the local database's tables).
        // As the app: no stock balance card or stock sync tile in polio
        // campaigns.
        final isPolio =
            account.project?.projectType?.toUpperCase().contains('POLIO') ==
                true;
        final extraTiles = <Widget>[
          if (account.signedIn) ...[
            if (account.allows('HOME_SYNC_DATA_LABEL'))
              _HomeItemCard(
                icon: Icons.sync_alt,
                label: tr(context, 'HOME_SYNC_DATA_LABEL'),
                onPressed: () => runManualSync(context),
              ),
            if (account.allows('HOME_BENEFICIARY_ID_LABEL'))
              _HomeItemCard(
                icon: Icons.account_box,
                label: tr(context, 'HOME_BENEFICIARY_ID_LABEL'),
                onPressed: () =>
                    context.router.push(const AppBeneficiaryIdRoute()),
              ),
            if (!isPolio &&
                (account.roleActions == null
                    ? StockDownsync.hasStockRole(account)
                    : account.allows('HOME_STOCK_SYNC_DATA_LABEL')))
              _HomeItemCard(
                icon: Icons.sync_alt,
                label: tr(context, 'HOME_STOCK_SYNC_DATA_LABEL'),
                onPressed: () => runStockDownload(context),
              ),
            _HomeItemCard(
              icon: Icons.table_chart,
              label: tr(context, 'HOME_DB_LABEL'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      DriftDbViewer(context.read<LocalSqlDataStore>()),
                ),
              ),
            ),
          ],
        ];
        // As the app: with the role's actions known, the app's cards in its
        // order, each shown when its label is one of the actions. Without
        // them (console embed), a tile per config, then the app's extras.
        final tiles = account.signedIn && account.roleActions != null
            ? _roleActionCards(context, account, moduleConfigs, isPolio)
            : [
                for (final c in configs) _configTile(context, c),
                ...extraTiles,
              ];
        return Scaffold(
          backgroundColor: theme.colorTheme.generic.background,
          body: SizedBox(
            height: MediaQuery.of(context).size.height,
            child: ScrollableContent(
              header: Column(children: [
                const PreviewAppHeader(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: spacer4, vertical: spacer2),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                        '${account.project?.name ?? ''}'
                        '${account.boundary?.name != null ? ' · ${account.boundary!.name}' : ''}',
                        style: textTheme.bodyS,
                      ),
                    ),
                    if (account.loadingConfigs)
                      const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                  ]),
                ),
                // As the app's home: the stock balance card for roles with
                // stock management ("Manage stock" in the role's actions).
                if (account.signedIn &&
                    account.project != null &&
                    !isPolio &&
                    account.roleActions?.contains('HOME_MANAGE_STOCK_LABEL') ==
                        true)
                  _HomeStockBalance(
                      key: ValueKey('stock-${account.project!.id}')),
                // As the app's home: "My progress" for distributors and
                // registrars (today's served beneficiaries vs the target).
                if (account.signedIn &&
                    account.project != null &&
                    account.roles.any((r) =>
                        r['code'] == 'DISTRIBUTOR' || r['code'] == 'REGISTRAR'))
                  _HomeProgress(key: ValueKey(account.project!.id)),
              ]),
              footer: const Padding(
                padding: EdgeInsets.only(bottom: spacer2),
                child: PoweredByDigit(version: _previewVersion),
              ),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.only(
                      left: spacer2, right: spacer2, top: spacer2),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => tiles[i],
                      childCount: tiles.length,
                    ),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount:
                          width < 600 ? 3 : (width / 176).floor().clamp(3, 8),
                      childAspectRatio: 104 / 128,
                      mainAxisSpacing: spacer3,
                      crossAxisSpacing: spacer3,
                    ),
                  ),
                ),
              ],
              children: [
                if (account.signedIn) const PendingSyncCard(),
                if (account.configsError != null)
                  Padding(
                    padding: const EdgeInsets.all(spacer4),
                    child: Text(account.configsError!,
                        style: textTheme.bodyS
                            .copyWith(color: theme.colorTheme.alert.error)),
                  ),
                if (!account.loadingConfigs &&
                    account.configsError == null &&
                    configs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(spacer4),
                    child: Text('No modules are configured for this project.',
                        style: textTheme.bodyS),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Same look as the app's HomeItemCard.
class _HomeItemCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const _HomeItemCard(
      {required this.icon, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    return Material(
      color: theme.colorTheme.paper.primary,
      borderRadius: BorderRadius.circular(radius4),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(radius4),
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorTheme.paper.primary,
            borderRadius: BorderRadius.circular(radius4),
            boxShadow: [
              BoxShadow(
                color: theme.colorTheme.text.primary.withOpacity(.16),
                offset: const Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(
              horizontal: spacer2, vertical: spacer3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: spacer12,
                child: Center(
                  child: Icon(icon,
                      color: onPressed == null
                          ? theme.disabledColor
                          : theme.colorTheme.primary.primary1,
                      size: 40),
                ),
              ),
              const SizedBox(height: spacer2),
              SizedBox(
                height: spacer12,
                child: Center(
                  child: Text(label,
                      style: textTheme.bodyS,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The app's BeneficiaryProgressBar on home, with the signed-in project
/// applied to the flow builder first (the bar reads it from there).
class _HomeProgress extends StatelessWidget {
  const _HomeProgress({super.key});

  @override
  Widget build(BuildContext context) {
    _applySession(context.read<DigitAccount>());
    return BeneficiaryProgressBar(
      label: tr(context, 'HOME_MY_PROGRESS'),
      prefixLabel: tr(context, 'PROGRESS_INDICATOR_PREFIX_LABEL'),
    );
  }
}
