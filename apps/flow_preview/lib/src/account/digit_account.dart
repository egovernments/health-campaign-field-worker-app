import 'package:collection/collection.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flow_preview/src/flows/config_loader.dart' show parseConfig;
import 'package:flow_preview/src/embed/embed.dart' show isEmbedded;
import 'package:flow_preview/src/data/master_data.dart';
import 'package:flow_preview/src/core/saved_session.dart';
import 'package:flow_preview/src/messages/messages_loader.dart'
    show
        MessageServerSettings,
        fetchMessagesFor,
        fetchProjectConfigs,
        prefetchMdmsOptions,
        useDevProxy;
import 'package:flow_preview/src/core/session.dart';
import 'package:flow_preview/src/core/http.dart';
import 'package:flow_preview/src/data/repositories.dart' show PreviewIsar;
import 'package:flow_preview/src/core/platform/browser.dart' show isOnline;

/// A real DIGIT sign-in for the preview, so flows run with the user's actual
/// project, project type (cycles, eligibility) and boundary, as on a phone.
///
/// - Sign-in uses the same request as the app (AuthRepository: form-encoded
///   `user/oauth/token` with the app's client Basic header).
/// - Projects and boundaries are read with digit_data_model's own remote
///   repositories (the classes the app uses), sending the token in
///   RequestInfo as the app's AuthTokenInterceptor does.
/// - The token lives only in memory for this page; nothing is written to the
///   server and no credentials are stored.
/// - Requests go through tool/serve.py's proxy when served locally (DIGIT
///   servers block other origins via CORS).
class DigitAccount extends ChangeNotifier {
  String? _token;
  Map<String, dynamic>? _userInfo;
  String? host;
  String? tenantId;
  String? hierarchyType;
  List<ProjectModel> projects = const [];
  ProjectModel? project;

  /// The working boundary: the project's boundary until the user picks a
  /// lower level on the boundary selection screen, as in the app.
  BoundaryModel? boundary;

  /// The project's boundary and everything under it (flattened, with
  /// materializedPath), for the boundary selection screen.
  List<BoundaryModel> boundaryTree = const [];

  /// The home items the user's roles may see: the displayName of each
  /// action from the access service, as the app's AuthBloc loads them at
  /// login (access/v1/actions/mdms/_get, actionMaster "actions-test").
  /// Null when unknown (console embed, or not loaded yet): nothing hidden.
  Set<String>? roleActions;

  /// Whether the home item labelled [label] is in the role's actions.
  bool allows(String label) => roleActions?.contains(label) ?? true;

  /// Flow configs created for the selected project (MDMS FormConfig).
  List<Map<String, dynamic>> projectConfigs = const [];
  bool loadingConfigs = false;
  String? configsError;

  /// The local database, for the project's facilities and products
  /// (set at start-up).
  LocalSqlDataStore? sql;

  bool get signedIn => _token != null;
  String get userName =>
      (_userInfo?['name'] ?? _userInfo?['userName'] ?? '').toString();
  String? get userUuid => _userInfo?['uuid'] as String?;
  List<Map<String, dynamic>> get roles => [
        for (final r in (_userInfo?['roles'] as List? ?? const []))
          {'code': r['code'], 'name': r['name']}
      ];

  UserModel? get user => _userInfo == null
      ? null
      : UserModel(
          uuid: _userInfo!['uuid'] as String?,
          userName: _userInfo!['userName'] as String?,
          name: _userInfo!['name'] as String?,
          mobileNumber: _userInfo!['mobileNumber'] as String?,
          tenantId: _userInfo!['tenantId'] as String?,
        );

  static bool get _local => useDevProxy;

  /// Paths from HCM-SERVICE-REGISTRY (same on DIGIT HCM environments).
  static const _loginPath = '/user/oauth/token';
  static const _staffSearch = '/health-project/staff/v1/_search';
  static const _projectSearch = '/health-project/v1/_search';
  static const _roleActionsPath = '/access/v1/actions/mdms/_get';
  static const _boundarySearch =
      '/boundary-service/boundary-relationships/_search';

  /// A client for the signed-in user's server (token in RequestInfo).
  Dio api() => _dio();

  Dio _dio() {
    final base = host!.endsWith('/') ? host! : '$host/';
    final dio = previewDio(BaseOptions(
      baseUrl: _local ? '${Uri.base.origin}/digit-proxy' : base.substring(0, base.length - 1),
      headers: _local ? {'X-Digit-Upstream': base} : null,
    ));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      if (options.data is Map) {
        options.data = {
          ...options.data as Map,
          'RequestInfo': {
            'apiId': 'hcm',
            'ver': '.01',
            'ts': DateTime.now().millisecondsSinceEpoch,
            'action': options.path.split('/').last,
            'did': '1',
            'key': '1',
            'authToken': _token,
            'userInfo': _userInfo,
            'tenantId': tenantId,
          },
        };
      }
      handler.next(options);
    }));
    return dio;
  }

  /// Signs in. [password] is sent once to the server and not kept.
  Future<void> signIn({
    required String username,
    required String password,
    String? tenant,
  }) async {
    final s = await MessageServerSettings.load();
    host = s.host;
    tenantId = (tenant == null || tenant.isEmpty) ? s.tenant : tenant;
    hierarchyType = s.hierarchy;
    final base = host!.endsWith('/') ? host! : '$host/';
    final form = {
      'username': username,
      'password': password,
      'userType': 'EMPLOYEE',
      'tenantId': tenantId,
      'scope': 'read',
      'grant_type': 'password',
    }
        .entries
        .map((e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent('${e.value}')}')
        .join('&');
    final Response res;
    try {
      res = await previewDio().post(
        _local ? '/digit-proxy$_loginPath' : '${base.substring(0, base.length - 1)}$_loginPath',
        data: form,
        options: Options(headers: {
          'content-type': 'application/x-www-form-urlencoded',
          // The app's public client id (AuthRepository), not a secret.
          'authorization': 'Basic ZWdvdi11c2VyLWNsaWVudDo=',
          if (_local) 'X-Digit-Upstream': base,
        }),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final body = e.response?.data;
      final reason = body is Map
          ? (body['error_description'] ?? body['error'] ?? body['message'])
          : null;
      throw Exception(reason != null
          ? 'Sign-in failed ($status): $reason'
          : status == 400 || status == 401
              ? 'Sign-in failed ($status): check the username, password and tenant.'
              : 'Sign-in failed (${status ?? e.type.name}).');
    }
    final data = res.data;
    if (data is! Map || data['access_token'] == null) {
      throw Exception('Sign-in failed: unexpected response.');
    }
    _token = data['access_token'] as String;
    _userInfo = Map<String, dynamic>.from(data['UserRequest'] as Map);
    // Searches take their tenantId from DigitDataModelSingleton.
    useTenant(tenantId!);
    await loadRoleActions();
    notifyListeners();
  }

  /// The role's home actions (see [roleActions]). On failure the saved ones
  /// stay, as the app keeps them in its secure store.
  Future<void> loadRoleActions() async {
    if (!signedIn) return;
    try {
      final res = await _dio().post<dynamic>(_roleActionsPath, data: {
        'roleCodes': [for (final r in roles) r['code']],
        'tenantId': tenantId,
        'actionMaster': 'actions-test',
        'enabled': true,
      });
      final actions = res.data is Map ? res.data['actions'] : null;
      if (actions is List) {
        roleActions = {
          for (final a in actions)
            if (a is Map && a['displayName'] != null)
              a['displayName'].toString(),
        };
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Preview: could not load the role actions: $e');
    }
  }

  /// Embed mode: uses the session of the page hosting the preview (the
  /// campaign console) instead of signing in again. [userInfo] is DIGIT's
  /// user object (uuid, userName, name, mobileNumber, tenantId, roles).
  void adoptSession({
    required String host,
    required String tenantId,
    required String token,
    required Map<String, dynamic> userInfo,
    String? hierarchyType,
  }) {
    this.host = host;
    this.tenantId = tenantId;
    if (hierarchyType != null) this.hierarchyType = hierarchyType;
    _token = token;
    _userInfo = userInfo;
    useTenant(tenantId);
    notifyListeners();
  }

  /// Embed mode: the campaign's project by its referenceID (the console's
  /// campaignNumber), without needing a staff assignment. A campaign has one
  /// project per boundary; the root one (no parent) is used.
  Future<ProjectModel> loadProjectByReference(String referenceId) async {
    if (!signedIn) throw StateError('Not signed in');
    final repo = ProjectRemoteRepository(_dio(),
        actionMap: {ApiOperation.search: _projectSearch});
    final found = await repo.search(
        ProjectSearchModel(referenceID: referenceId, tenantId: tenantId));
    if (found.isEmpty) {
      throw Exception('No project found for campaign $referenceId.');
    }
    final root = found.firstWhereOrNull(
            (p) => p.parent == null || p.parent!.isEmpty) ??
        found.first;
    projects = [root];
    notifyListeners();
    return root;
  }

  /// Unsaved configs sent by the host page, by module name. On the home
  /// screen they replace the saved FormConfig of the same name.
  final Map<String, Map<String, dynamic>> draftConfigs = {};

  void setDraftConfig(Map<String, dynamic> config) {
    draftConfigs[(config['name'] ?? 'Preview').toString()] = config;
    notifyListeners();
  }

  /// Saved configs with drafts in place of (or added to) them.
  List<Map<String, dynamic>> get homeConfigs {
    if (draftConfigs.isEmpty) return projectConfigs;
    final out = [
      for (final c in projectConfigs)
        draftConfigs[(c['name'] ?? '').toString()] ?? c,
    ];
    final saved = {for (final c in projectConfigs) (c['name'] ?? '').toString()};
    out.addAll(draftConfigs.entries
        .where((e) => !saved.contains(e.key))
        .map((e) => e.value));
    return out;
  }

  Timer? _saveTimer;

  /// Saves the session (debounced) after every change, so a reload can
  /// restore it. Not in the console embed, whose session is the console's.
  @override
  void notifyListeners() {
    super.notifyListeners();
    final db = sql;
    if (db == null || isEmbedded) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), () {
      saveSession(db, signedIn ? _toSession() : null).catchError(
          (Object e) => debugPrint('Preview: could not save the session: $e'));
    });
  }

  Map<String, dynamic> _toSession() => {
        'host': host,
        'tenantId': tenantId,
        'hierarchyType': hierarchyType,
        'token': _token,
        'userInfo': _userInfo,
        'roleActions': roleActions?.toList(),
        'projects': [for (final p in projects) p.toMap()],
        'projectId': project?.id,
        'boundary': boundary?.toMap(),
        'boundaryTree': [for (final b in boundaryTree) b.toMap()],
        'projectConfigs': projectConfigs,
      };

  /// Restores the session saved by an earlier visit. Returns whether there
  /// was one. The token may have expired; server calls then fail until the
  /// user signs in again (Logout, then Login).
  Future<bool> restoreSession() async {
    final db = sql;
    if (db == null || isEmbedded) return false;
    try {
      final s = await loadSavedSession(db);
      if (s == null || s['token'] == null || s['tenantId'] == null) return false;
      host = s['host'] as String?;
      tenantId = s['tenantId'] as String;
      hierarchyType = s['hierarchyType'] as String?;
      _token = s['token'] as String;
      _userInfo = Map<String, dynamic>.from(s['userInfo'] as Map);
      final saved = s['roleActions'];
      roleActions = saved is List ? {for (final a in saved) '$a'} : null;
      projects = [
        for (final p in (s['projects'] as List? ?? const []))
          ProjectModelMapper.fromMap(Map<String, dynamic>.from(p as Map))
      ];
      project = projects.firstWhereOrNull((p) => p.id == s['projectId']);
      boundary = s['boundary'] == null
          ? null
          : BoundaryModelMapper.fromMap(
              Map<String, dynamic>.from(s['boundary'] as Map));
      boundaryTree = [
        for (final b in (s['boundaryTree'] as List? ?? const []))
          BoundaryModelMapper.fromMap(Map<String, dynamic>.from(b as Map))
      ];
      projectConfigs = [
        for (final c in (s['projectConfigs'] as List? ?? const []))
          Map<String, dynamic>.from(c as Map)
      ];
      useTenant(tenantId!);
      final hierarchy = project?.additionalDetails?.hierarchyType ?? hierarchyType;
      if (hierarchy != null) {
        DigitDataModelSingleton().setHierarchyType(hierarchy);
      }
      return true;
    } catch (e) {
      debugPrint('Preview: could not restore the session: $e');
      return false;
    }
  }

  void signOut() {
    MessageServerSettings.signedInTenant = null;
    _token = null;
    _userInfo = null;
    roleActions = null;
    projects = const [];
    project = null;
    boundary = null;
    projectConfigs = const [];
    draftConfigs.clear();
    configsError = null;
    boundaryTree = const [];
    PreviewSession.apply();
    notifyListeners();
  }

  /// The user's projects, the way the app's ProjectBloc loads them: staff
  /// records for the user, then each project by id.
  Future<List<ProjectModel>> loadProjects() async {
    final uuid = userUuid;
    if (!signedIn || uuid == null) throw StateError('Not signed in');
    final dio = _dio();
    final staffRepo = ProjectStaffRemoteRepository(dio,
        actionMap: {ApiOperation.search: _staffSearch});
    final projectRepo = ProjectRemoteRepository(dio,
        actionMap: {ApiOperation.search: _projectSearch});
    final staff = await staffRepo.search(ProjectStaffSearchModel(staffId: [uuid]));
    final found = <ProjectModel>[];
    for (final s in staff.whereNot((e) => e.projectId == null)) {
      found.addAll(await projectRepo.search(
          ProjectSearchModel(id: s.projectId, tenantId: s.tenantId ?? tenantId)));
    }
    projects = found.toSet().toList()
      ..sort((a, b) => (a.name).compareTo(b.name));
    notifyListeners();
    return projects;
  }

  /// Picks [p] and loads its boundary (code and name) the way the app does:
  /// boundary-relationships search for the project's boundary code in the
  /// project's hierarchy, saved to the local boundary table
  /// (boundaryLocalRepository.bulkCreate in the app's ProjectBloc). Offline,
  /// or when the search fails, the tree comes from that table instead.
  Future<void> selectProject(ProjectModel p) async {
    final same = project?.id == p.id;
    final savedTree = same ? boundaryTree : const <BoundaryModel>[];
    project = p;
    final hierarchy = p.additionalDetails?.hierarchyType ?? hierarchyType;
    if (hierarchy != null) DigitDataModelSingleton().setHierarchyType(hierarchy);
    boundary = null;
    boundaryTree = const [];
    final code = p.address?.boundary;
    final online = isOnline();
    if (code != null) {
      List<BoundaryModel>? fetched;
      if (online) {
        try {
          final repo = BoundaryRemoteRepository(_dio(),
              actionMap: {ApiOperation.search: _boundarySearch});
          fetched = await repo.search(BoundarySearchModel(
            codes: code,
            boundaryType: p.address?.boundaryType,
            hierarchyType: hierarchy,
            tenantId: tenantId,
          ));
          await _saveBoundaries(fetched);
        } catch (e) {
          debugPrint('Preview: boundary search failed: $e');
        }
      }
      // As the app offline: what was downloaded for this project.
      final tree = fetched ??
          (savedTree.isNotEmpty ? savedTree : await _storedBoundaries(code));
      boundaryTree = tree;
      boundary = tree.firstWhereOrNull((b) => b.code == code) ??
          tree.firstOrNull ??
          BoundaryModel(
              code: code,
              name: code,
              boundaryType: p.address?.boundaryType,
              tenantId: tenantId);
    }
    if (!online) {
      if (!same) {
        projectConfigs = const [];
        configsError =
            'Offline: this project\'s configs have not been downloaded yet.';
      }
      notifyListeners();
      return;
    }
    notifyListeners();
    await loadProjectConfigs(keepOnError: same);
    // Facilities and products, for the stock, referral and delivery
    // components. Not awaited: the flows can open while it downloads.
    final db = sql;
    if (db != null && signedIn) {
      downloadProjectMasterData(_dio(), db, p, tenantId: tenantId)
          .then((_) => notifyListeners());
    }
  }

  BoundaryLocalRepository? _boundaryStore() {
    final db = sql;
    return db == null
        ? null
        : BoundaryLocalRepository(db, BoundaryOpLogManager(PreviewIsar()));
  }

  /// The project's boundary tree into the local boundary table.
  Future<void> _saveBoundaries(List<BoundaryModel> list) async {
    if (list.isEmpty) return;
    try {
      await _boundaryStore()?.bulkCreate(list);
    } catch (e) {
      debugPrint('Preview: could not save boundaries: $e');
    }
  }

  /// [code] and everything under it, from the local boundary table.
  Future<List<BoundaryModel>> _storedBoundaries(String code) async {
    try {
      return await _boundaryStore()?.search(BoundarySearchModel(codes: code)) ??
          const [];
    } catch (e) {
      debugPrint('Preview: could not read saved boundaries: $e');
      return const [];
    }
  }

  /// Pulls every FormConfig created for the selected project.
  /// [keepOnError]: a refresh of a restored session (maybe offline) keeps
  /// the saved configs if the server cannot be reached.
  Future<void> loadProjectConfigs({bool keepOnError = false}) async {
    final ref = project?.referenceID;
    final previous = projectConfigs;
    if (!keepOnError) projectConfigs = const [];
    configsError = null;
    if (ref == null) {
      configsError = 'This project has no reference ID, so its configs cannot be found.';
      notifyListeners();
      return;
    }
    loadingConfigs = true;
    notifyListeners();
    try {
      projectConfigs = await fetchProjectConfigs(ref, tenantId: tenantId);
    } catch (e) {
      if (keepOnError && previous.isNotEmpty) {
        projectConfigs = previous;
      } else {
        configsError = 'Could not load configs for $ref: $e';
      }
    } finally {
      loadingConfigs = false;
      notifyListeners();
    }
    unawaited(_prefetchModuleMessages());
    unawaited(prefetchMdmsOptions(projectConfigs));
  }

  /// Fetches every module's messages once while online, as the app downloads
  /// its localisations at login, so modules show their labels offline too
  /// (the service worker keeps the responses).
  Future<void> _prefetchModuleMessages() async {
    for (final c in projectConfigs) {
      try {
        await fetchMessagesFor(parseConfig(jsonEncode(c)));
      } catch (_) {
        // Offline or not a module config: skip.
      }
    }
  }

  /// Sets the working boundary chosen on the boundary selection screen.
  void selectBoundary(BoundaryModel b) {
    boundary = b;
    notifyListeners();
  }

  /// The selected project's type (cycles, deliveries, eligibility), as the
  /// app reads it (context.selectedProjectType).
  ProjectTypeModel? get projectType => project?.additionalDetails?.projectType;
}
