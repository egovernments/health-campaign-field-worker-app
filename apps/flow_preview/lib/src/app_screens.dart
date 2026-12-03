// App-like screens for the preview: login, project selection and home, built
// with the same DIGIT UI components, texts (localisation keys) and layout as
// the field worker app (apps/health_campaign_field_worker_app/lib/pages/
// login.dart, project_selection.dart, home.dart, widgets/home/
// home_item_card.dart), so reviewers see what field workers see.
import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/ComponentTheme/back_button_theme.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/digit_back_button.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:drift_db_viewer/drift_db_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config_loader.dart';
import 'digit_account.dart';
import 'embed/embed.dart';
import 'launcher.dart';
import 'localization.dart';
import 'messages_loader.dart';
import 'browser_storage_stub.dart'
    if (dart.library.js_interop) 'browser_storage_web.dart' show isOnline;
import 'router.dart';
import 'sync/preview_sync.dart';
import 'sync/sync_ui.dart';
import 'package:hcm_custom_widgets/hcm_custom_widgets.dart';
import 'package:digit_flow_builder/utils/utils.dart';
import 'session.dart';

const _previewVersion = 'preview';

/// The app's pre-login messages (hcm-login, hcm-common, hcm-home).
Future<void> _loadShellMessages(BuildContext context) =>
    loadShellMessagesInto(context.read<PreviewMessages>());

String _t(BuildContext context, String key) =>
    context.read<PreviewMessages>().translate(key);

void _toast(BuildContext context, String message, {bool error = true}) {
  Toast.showToast(context,
      message: message, type: error ? ToastType.error : ToastType.success);
}

/// Header like the app's BackNavigationHelpHeaderWidget: back on the left,
/// logout on the right.
class PreviewAppHeader extends StatelessWidget {
  final bool showBack;
  final bool showLogout;

  const PreviewAppHeader({this.showBack = false, this.showLogout = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(spacer4, spacer4, spacer4, 0),
      child: Row(children: [
        if (showBack && context.router.canPop())
          DigitBackButton(
            digitBackButtonThemeData: const DigitBackButtonThemeData().copyWith(
              context: context,
              backDigitButtonIcon: Icon(
                Icons.arrow_left,
                size: MediaQuery.of(context).size.width < 500
                    ? Theme.of(context).spacerTheme.spacer5
                    : Theme.of(context).spacerTheme.spacer6,
                color: Theme.of(context).colorTheme.primary.primary2,
              ),
            ),
            handleBack: () => context.router.maybePop(),
            label: _t(context, 'CORE_COMMON_BACK'),
          ),
        const Spacer(),
        // In the console the session is the console's; no logout here.
        if (showLogout && !isEmbedded)
          DigitButton(
            label: _t(context, 'CORE_COMMON_LOGOUT'),
            prefixIcon: Icons.logout_outlined,
            onPressed: () {
              // As the app: no logout offline, so the user is not locked
              // out of the device's data until a connection comes back.
              if (!isOnline()) {
                _toast(context, _t(context, 'ERR_NOT_CONNECTED_TO_INTERNET'));
                return;
              }
              context.read<DigitAccount>().signOut();
              context.router.replaceAll([const AppLanguageRoute()]);
            },
            type: DigitButtonType.tertiary,
            size: DigitButtonSize.medium,
            capitalizeLetters: false,
          ),
      ]),
    );
  }
}

/// Start page: the app-like language selection then login, or the developer page for `?config=`
/// links.
class PreviewEntryPage extends StatefulWidget {
  const PreviewEntryPage({super.key});

  @override
  State<PreviewEntryPage> createState() => _PreviewEntryPageState();
}

class _PreviewEntryPageState extends State<PreviewEntryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final q = Uri.base.queryParameters;
      final account = context.read<DigitAccount>();
      if (isEmbedded) {
        context.router.replace(const EmbedRoute());
      } else if (q.containsKey('config') || q['tools'] == '1') {
        context.router.replace(const PreviewHomeRoute());
      } else if (account.signedIn) {
        // As the app after a restart: signed in, choose the project.
        context.router.replace(const AppProjectsRoute());
      } else {
        context.router.replace(const AppLanguageRoute());
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// Same layout as the app's LoginPage.
class AppLoginPage extends StatefulWidget {
  const AppLoginPage({super.key});

  @override
  State<AppLoginPage> createState() => _AppLoginPageState();
}

class _AppLoginPageState extends State<AppLoginPage> {
  String _userId = '';
  String _password = '';
  String? _userError, _passwordError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadShellMessages(context);
  }

  Future<void> _login() async {
    setState(() {
      _userError = _userId.trim().isEmpty
          ? _t(context, 'USER_ID_PLACEHOLDER_IS_REQUIRED')
          : null;
      _passwordError = _password.isEmpty
          ? _t(context, 'PASSWORD_PLACEHOLDER_IS_REQUIRED')
          : null;
    });
    if (_userError != null || _passwordError != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    final account = context.read<DigitAccount>();
    try {
      await account.signIn(
          username: _userId.trim(), password: _password.trim());
      _password = '';
      if (!mounted) return;
      final projects = await account.loadProjects();
      if (!mounted) return;
      // Opened for one campaign (?campaign=<campaign number>, e.g. from the
      // console's "Preview mobile app"): go straight to it when this user is
      // assigned to it; otherwise choose a project as in the app.
      final campaign = Uri.base.queryParameters['campaign'];
      final match = campaign == null
          ? null
          : projects.where((p) => p.referenceID == campaign).firstOrNull;
      // As the app: once signed in, the pre-login screens (language, login)
      // are gone, so back never returns to them.
      if (match != null) {
        await account.selectProject(match);
        if (mounted) context.router.replaceAll([const AppBoundaryRoute()]);
      } else {
        context.router.replaceAll([const AppProjectsRoute()]);
      }
    } catch (e) {
      if (mounted) {
        _toast(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    return Scaffold(
      appBar: AppBar(
        foregroundColor: theme.colorTheme.paper.primary,
        backgroundColor: theme.colorTheme.primary.primary2,
        actions: [
          // Not in the console's "Preview mobile app" (?campaign=...): there
          // the preview should look like the app.
          if (!Uri.base.queryParameters.containsKey('campaign'))
            IconButton(
              tooltip: 'Developer tools (paste or link a config)',
              icon: const Icon(Icons.developer_mode),
              onPressed: () => context.router.push(const PreviewHomeRoute()),
            ),
        ],
      ),
      body: ScrollableContent(
        children: [
          DigitCard(
            margin: const EdgeInsets.all(spacer2),
            children: [
              Text(
                _t(context, 'LOGIN_LABEL_TEXT'),
                style: textTheme.headingXl
                    .copyWith(color: theme.colorTheme.primary.primary2),
              ),
              LabeledField(
                label: _t(context, 'USER_ID_PLACEHOLDER'),
                capitalizedFirstLetter: false,
                isRequired: true,
                child: DigitTextFormInput(
                  keyboardType: TextInputType.text,
                  errorMessage: _userError,
                  onChange: (v) => _userId = v,
                ),
              ),
              LabeledField(
                label: _t(context, 'PASSWORD_PLACEHOLDER'),
                isRequired: true,
                child: DigitPasswordFormInput(
                  errorMessage: _passwordError,
                  keyboardType: TextInputType.text,
                  onChange: (v) => _password = v,
                ),
              ),
              DigitButton(
                label: _busy
                    ? '${_t(context, 'LOGIN_ACTION_LABEL')}…'
                    : _t(context, 'LOGIN_ACTION_LABEL'),
                type: DigitButtonType.primary,
                onPressed: _busy ? () {} : _login,
                size: DigitButtonSize.large,
                mainAxisSize: MainAxisSize.max,
              ),
              DigitButton(
                label: _t(context, 'FORGOT_PASSWORD_ACTION_LABEL'),
                capitalizeLetters: false,
                mainAxisSize: MainAxisSize.max,
                type: DigitButtonType.tertiary,
                size: DigitButtonSize.medium,
                onPressed: () => _toast(
                    context, _t(context, 'FORGOT_PASSWORD_CONTENT_TEXT'),
                    error: false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Same layout as the app's ProjectSelectionPage.
class AppProjectsPage extends StatefulWidget {
  const AppProjectsPage({super.key});

  @override
  State<AppProjectsPage> createState() => _AppProjectsPageState();
}

class _AppProjectsPageState extends State<AppProjectsPage> {
  bool _busy = false;

  Future<void> _select(ProjectModel p) async {
    setState(() => _busy = true);
    try {
      await context.read<DigitAccount>().selectProject(p);
      if (mounted) context.router.replace(const AppBoundaryRoute());
    } catch (e) {
      if (mounted) _toast(context, 'Could not open ${p.name}: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    final projects = context.read<DigitAccount>().projects;
    return Scaffold(
      body: ScrollableContent(
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PreviewAppHeader(),
            Padding(
              padding: const EdgeInsets.all(spacer4),
              child: Text(
                _t(context, 'PROJECT_DETAILS_LABEL'),
                style: textTheme.headingXl
                    .copyWith(color: theme.colorTheme.primary.primary2),
              ),
            ),
          ],
        ),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (projects.isEmpty)
            Padding(
              padding: const EdgeInsets.all(spacer4),
              child: Text(_t(context, 'NO_PROJECTS_ASSIGNED'),
                  style: textTheme.bodyL),
            ),
          for (final p in projects)
            Padding(
              padding: const EdgeInsets.all(spacer2),
              child: _ProjectMenuCard(
                heading: p.name,
                onTap: _busy ? null : () => _select(p),
              ),
            ),
        ],
      ),
    );
  }
}

/// Same as the app's _ProjectMenuCard.
class _ProjectMenuCard extends StatelessWidget {
  final String heading;
  final VoidCallback? onTap;

  const _ProjectMenuCard({required this.heading, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final headingStyle = theme
        .digitTextTheme(context)
        .headingM
        .copyWith(color: theme.colorTheme.primary.primary2);
    final iconSize = (headingStyle.fontSize ?? spacer5) + spacer1;
    return InkWell(
      onTap: onTap,
      child: DigitCard(
        spacing: spacer3,
        children: [
          Row(children: [
            Icon(Icons.article,
                size: iconSize, color: theme.colorTheme.primary.primary1),
            const SizedBox(width: spacer3),
            Expanded(child: Text(heading, style: headingStyle)),
          ]),
        ],
      ),
    );
  }
}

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

/// Configs that are not home-screen tiles: app pages, and HOUSEHOLDSTRATEGY
/// ("Enumeration & Vaccination"), which the preview does not show.
const _notHomeModules = {'PERMISSIONHANDLER', 'HOUSEHOLDSTRATEGY'};

/// Same layout as the app's HomePage: header, a grid of module tiles and
/// "Powered by DIGIT".
class AppHomePage extends StatelessWidget {
  const AppHomePage({super.key});

  /// Like the app: a tile first asks to confirm the current boundary
  /// (CurrentBoundaryPage), which then opens the module.
  Future<void> _open(BuildContext context, Map<String, dynamic> config) async {
    final PreviewModule module;
    try {
      module = parseConfig(jsonEncode(config));
    } on ConfigError catch (e) {
      _toast(context, e.message);
      return;
    }
    _pendingModule = module;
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
        final configs = account.homeConfigs
            .where((c) =>
                !_notHomeModules.contains(c['name']) &&
                c['disabled'] != true &&
                c['flows'] is List &&
                (c['flows'] as List).isNotEmpty)
            .toList();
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
                      (context, i) {
                        // Last tiles: Sync data, Beneficiary ID (download)
                        // and DB (the local database's tables), as on the
                        // app's home.
                        if (i == configs.length + 2) {
                          return _HomeItemCard(
                            icon: Icons.table_chart,
                            label: _t(context, 'HOME_DB_LABEL'),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => DriftDbViewer(
                                    context.read<LocalSqlDataStore>()),
                              ),
                            ),
                          );
                        }
                        if (i == configs.length + 1) {
                          return _HomeItemCard(
                            icon: Icons.account_box,
                            label: _t(context, 'HOME_BENEFICIARY_ID_LABEL'),
                            onPressed: () => context.router
                                .push(const AppBeneficiaryIdRoute()),
                          );
                        }
                        if (i == configs.length) {
                          return _HomeItemCard(
                            icon: Icons.sync_alt,
                            label: _t(context, 'HOME_SYNC_DATA_LABEL'),
                            onPressed: () => runManualSync(context),
                          );
                        }
                        final c = configs[i];
                        final name = (c['name'] ?? '').toString();
                        final tile = _moduleTiles[name.toUpperCase()] ??
                            (Icons.apps, 'HOME_${name.toUpperCase()}_LABEL');
                        final label = _t(context, tile.$2);
                        return _HomeItemCard(
                          icon: tile.$1,
                          // Unknown label key: show the module name instead.
                          label: label == tile.$2 &&
                                  !_moduleTiles.containsKey(name.toUpperCase())
                              ? name
                              : label,
                          onPressed: () => _open(context, c),
                        );
                      },
                      childCount: configs.length + (account.signedIn ? 3 : 0),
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

/// Same layout and rules as the app's BoundarySelectionPage: a card
/// "Choose boundaries" with one required dropdown per hierarchy level, each
/// listing the boundaries under the level above, labelled
/// `<HIERARCHY>_<level>`, names translated from their codes; Submit sets the
/// lowest choice as the working boundary. The last level takes up to
/// BOUNDARY_LAST_LEVEL_MAX_SELECTION boundaries (MDMS HCM.APP_CONFIG; 1 when
/// unset), as in the app. On Submit, a distributor downloads the
/// beneficiaries of the chosen boundaries, with the app's dialogs
/// (sync/sync_ui.dart runBoundaryDownload).
class AppBoundaryPage extends StatefulWidget {
  const AppBoundaryPage({super.key});

  @override
  State<AppBoundaryPage> createState() => _AppBoundaryPageState();
}

class _AppBoundaryPageState extends State<AppBoundaryPage> {
  final Map<String, BoundaryModel> _selected = {};
  /// The last level's choices when more than one can be picked.
  List<BoundaryModel> _lastSelected = [];
  int _maxSelection = 1;
  bool _submitted = false;

  DigitAccount get _account => context.read<DigitAccount>();

  String get _hierarchy =>
      (_account.project?.additionalDetails?.hierarchyType ??
              _account.hierarchyType ??
              'ADMIN')
          .toUpperCase();

  /// Hierarchy levels present under the project, top first.
  List<String> get _levels {
    final byLevel = <String, int>{};
    for (final b in _account.boundaryTree) {
      final label = b.label;
      if (label == null) continue;
      final depth = b.materializedPathList.length;
      byLevel[label] = byLevel.containsKey(label)
          ? (byLevel[label]! < depth ? byLevel[label]! : depth)
          : depth;
    }
    return byLevel.keys.toList()
      ..sort((a, b) => byLevel[a]!.compareTo(byLevel[b]!));
  }

  List<BoundaryModel> _itemsFor(int index, List<String> levels) {
    final label = levels[index];
    return _account.boundaryTree.where((b) {
      if (b.label != label) return false;
      if (index == 0) return true;
      final parent = _selected[levels[index - 1]];
      return parent != null && b.materializedPathList.contains(parent.code);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadBoundaryMessages();
    PreviewSync.downsyncSettings(_account).then((s) {
      if (!mounted) return;
      setState(() {
        _maxSelection = s.maxSelection;
        // A last-level choice made before the setting arrived carries over
        // to the multi-select instead of being lost.
        final levels = _levels;
        if (levels.isNotEmpty && _isMulti(levels.length - 1, levels)) {
          final chosen = _selected.remove(levels.last);
          if (chosen != null && _lastSelected.isEmpty) {
            _lastSelected = [chosen];
          }
        }
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoSelect());
  }

  /// The last level is a multi-select when it offers more than one boundary
  /// and more than one may be picked.
  bool _isMulti(int index, List<String> levels) =>
      index == levels.length - 1 &&
      _maxSelection > 1 &&
      _itemsFor(index, levels).length > 1;

  /// Boundary names and level labels live in hcm-boundary-<hierarchy>, and
  /// the download dialogs' texts in hcm-common and hcm-beneficiary, which the
  /// app loads with every module.
  Future<void> _loadBoundaryMessages() async {
    final store = context.read<PreviewMessages>();
    try {
      final s = await MessageServerSettings.load();
      store.addAll(await fetchMessages(
        host: s.host,
        tenantId: _account.tenantId ?? s.tenant,
        locale: lastMessagesLocale ?? s.locale,
        modules: 'hcm-common,hcm-beneficiary,'
            'hcm-boundary-${_hierarchy.toLowerCase()}',
      ));
    } catch (_) {
      // Names fall back to codes.
    }
  }

  /// Levels with a single choice (always the top one) are picked for you.
  void _autoSelect() {
    final levels = _levels;
    setState(() {
      for (var i = 0; i < levels.length; i++) {
        if (_selected.containsKey(levels[i])) continue;
        final items = _itemsFor(i, levels);
        if (items.length == 1) {
          _selected[levels[i]] = items.first;
        } else {
          break;
        }
      }
    });
  }

  void _pick(int index, List<String> levels, BoundaryModel b) {
    if (_selected[levels[index]]?.code == b.code) return;
    setState(() {
      _selected[levels[index]] = b;
      for (var i = index + 1; i < levels.length; i++) {
        _selected.remove(levels[i]);
      }
      _lastSelected = [];
    });
    _autoSelect();
  }

  void _submit(List<String> levels) {
    setState(() => _submitted = true);
    final missing = [
      for (var i = 0; i < levels.length; i++)
        if (!(_isMulti(i, levels)
                ? _lastSelected.isNotEmpty
                : _selected.containsKey(levels[i])) &&
            _itemsFor(i, levels).isNotEmpty)
          levels[i]
    ];
    if (missing.isNotEmpty) {
      _toast(context, _t(context, 'CORE_COMMON_REQUIRED'));
      return;
    }
    final multi = levels.isNotEmpty && _isMulti(levels.length - 1, levels);
    BoundaryModel? lowest;
    for (final l in levels) {
      lowest = _selected[l] ?? lowest;
    }
    if (multi) lowest = _lastSelected.first;
    lowest ??= _account.boundary;
    if (lowest != null) _account.selectBoundary(lowest);
    final toDownload = multi ? _lastSelected : [if (lowest != null) lowest];
    // As the app: a distributor who is online downloads the chosen
    // boundaries' data; offline, or anyone else, goes straight on and works
    // with what is already on the device.
    final distributor =
        _account.roles.any((r) => r['code'] == 'DISTRIBUTOR');
    if (distributor && toDownload.isNotEmpty && isOnline()) {
      runBoundaryDownload(context, toDownload, goHome: _continue);
    } else {
      _continue();
    }
  }

  void _continue() {
    if (!mounted) return;
    // Opened from "Choose another boundary": go back to it. Otherwise this is
    // the step after project selection: go home.
    if (context.router.canPop()) {
      context.router.maybePop();
    } else {
      context.router.replace(const AppHomeRoute());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    final levels = _levels;
    return Scaffold(
      body: ScrollableContent(
        header: const PreviewAppHeader(),
        footer: DigitCard(
          margin: const EdgeInsets.only(top: spacer2),
          children: [
            DigitButton(
              mainAxisSize: MainAxisSize.max,
              label: _t(context, 'CORE_COMMON_SUBMIT'),
              type: DigitButtonType.primary,
              size: DigitButtonSize.large,
              onPressed: () => _submit(levels),
            ),
          ],
        ),
        children: [
          DigitCard(
            margin: const EdgeInsets.all(spacer2),
            children: [
              Text(
                _t(context, 'CORE_COMMON_CHOOSE_BOUNDARIES'),
                style: textTheme.headingXl
                    .copyWith(color: theme.colorTheme.primary.primary2),
              ),
              if (levels.isEmpty)
                Text(
                  'No boundaries were found under this project\'s boundary '
                  '(${_account.project?.address?.boundary ?? '-'}). Submit to '
                  'continue with the project boundary.',
                  style: textTheme.bodyS,
                ),
              for (var i = 0; i < levels.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: spacer2),
                  child: _levelField(context, i, levels),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _levelField(BuildContext context, int i, List<String> levels) {
    final items = _itemsFor(i, levels);
    final selected = _selected[levels[i]];
    final disabled = i != 0 && _selected[levels[i - 1]] == null;
    String name(BoundaryModel b) => _t(context, b.code ?? '');
    if (_isMulti(i, levels)) {
      return LabeledField(
        capitalizedFirstLetter: false,
        label: _t(context, '${_hierarchy}_${levels[i]}'),
        isRequired: true,
        child: MultiSelectDropDown<int>(
          // A one-level hierarchy has no parent level.
          key: ValueKey(
              '${levels[i]}-${i > 0 ? _selected[levels[i - 1]]?.code : ''}'),
          sentenceCaseEnabled: false,
          maxItems: _maxSelection,
          maxItemWarningCallback: () => _toast(
              context, _t(context, 'CORE_COMMON_MAX_BOUNDARY_SELECTION_REACHED'),
              error: false),
          isDisabled: disabled,
          emptyItemText: _t(context, 'CORE_COMMON_NO_MATCH_FOUND'),
          errorMessage: _submitted && _lastSelected.isEmpty
              ? _t(context, 'CORE_COMMON_REQUIRED')
              : null,
          options: [
            for (final b in items)
              DropdownItem(name: name(b), code: b.code ?? ''),
          ],
          initialOptions: [
            for (final b in _lastSelected)
              DropdownItem(name: name(b), code: b.code ?? ''),
          ],
          onOptionSelected: (values) => setState(() => _lastSelected = [
                for (final v in values)
                  items.firstWhere((e) => e.code == v.code),
              ]),
        ),
      );
    }
    return LabeledField(
      capitalizedFirstLetter: false,
      label: _t(context, '${_hierarchy}_${levels[i]}'),
      isRequired: true,
      child: DigitDropdown<BoundaryModel>(
        key: ValueKey(
            '${levels[i]}-${_selected[i == 0 ? levels[0] : levels[i - 1]]?.code}'),
        onTap: () {},
        isDisabled: disabled,
        sentenceCaseEnabled: false,
        emptyItemText: _t(context, 'NO_OPTIONS_AVAILABLE'),
        errorMessage: _submitted && selected == null && items.isNotEmpty
            ? _t(context, 'CORE_COMMON_REQUIRED')
            : null,
        selectedOption: selected == null
            ? null
            : DropdownItem(name: name(selected), code: selected.code ?? ''),
        items: [
          for (final b in items)
            DropdownItem(name: name(b), code: b.code ?? ''),
        ],
        onSelect: (value) {
          final b = items.firstWhere((e) => e.code == value.code);
          _pick(i, levels, b);
        },
      ),
    );
  }
}

/// The module a home tile asked to open, waiting for the boundary to be
/// confirmed.
PreviewModule? _pendingModule;

/// Same as the app's CurrentBoundaryPage: "Select current boundary" with the
/// chosen boundary as a card (tap to continue into the module) and "Choose
/// another boundary".
class AppCurrentBoundaryPage extends StatelessWidget {
  const AppCurrentBoundaryPage({super.key});

  Future<void> _continue(BuildContext context) async {
    final module = _pendingModule;
    if (module == null) {
      context.router.maybePop();
      return;
    }
    await launchModule(context, module,
        loadMessages: true, onNote: (m) => _toast(context, m));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    final account = context.read<DigitAccount>();
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        final boundary = account.boundary;
        // Layout copied from the app's pages/current_boundary.dart.
        return Scaffold(
          body: ScrollableContent(
            header: const PreviewAppHeader(showBack: true, showLogout: false),
            children: [
              Padding(
                padding: const EdgeInsets.only(
                    left: spacer4,
                    right: spacer4,
                    top: spacer2,
                    bottom: spacer4),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    _t(context, 'CORE_COMMON_SELECT_CURRENT_BOUNDARY'),
                    style: textTheme.headingXl
                        .copyWith(color: theme.colorTheme.primary.primary2),
                    textAlign: TextAlign.left,
                  ),
                ),
              ),
              if (boundary != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: spacer4),
                  child: InkWell(
                    onTap: () => _continue(context),
                    child: DigitCard(children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                                _t(context, boundary.code ?? 'No Value'),
                                style: textTheme.headingM.copyWith(
                                    color: theme.colorTheme.text.primary)),
                          ),
                          Container(
                            decoration: BoxDecoration(
                                color: theme.colorTheme.primary.primary1,
                                borderRadius: BorderRadius.circular(50)),
                            child: Icon(Icons.arrow_forward,
                                color: theme.colorTheme.paper.primary),
                          ),
                        ],
                      ),
                    ]),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(spacer4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: spacer2),
                    Text(
                      _t(context,
                          'CORE_COMMON_WANT_TO_CHOOSE_ANOTHER_BOUNDARY'),
                      style: textTheme.headingS
                          .copyWith(color: theme.colorTheme.primary.primary2),
                    ),
                    const SizedBox(height: spacer2),
                    DigitButton(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.start,
                      type: DigitButtonType.secondary,
                      size: DigitButtonSize.medium,
                      prefixIcon: Icons.location_on_outlined,
                      label: _t(context, 'CORE_COMMON_CHOOSE_ANOTHER_BOUNDARY'),
                      onPressed: () =>
                          context.router.push(const AppBoundaryRoute()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}


/// The app's BeneficiaryProgressBar on home, with the signed-in project
/// applied to the flow builder first (the bar reads it from there).
class _HomeProgress extends StatelessWidget {
  const _HomeProgress({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.read<DigitAccount>();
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
    return BeneficiaryProgressBar(
      label: _t(context, 'HOME_MY_PROGRESS'),
      prefixLabel: _t(context, 'PROGRESS_INDICATOR_PREFIX_LABEL'),
    );
  }
}
