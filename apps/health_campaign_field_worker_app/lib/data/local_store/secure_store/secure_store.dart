import 'dart:convert';
import 'dart:math';

import 'package:digit_data_model/data_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/auth/auth_model.dart';
import '../../../models/role_actions/role_actions_model.dart';

class LocalSecureStore {
  static const accessTokenKey = 'accessTokenKey';
  static const refreshTokenKey = 'refreshTokenKey';
  static const userObjectKey = 'userObject';
  static const selectedProjectKey = 'selectedProject';
  static const selectedIndividualKey = 'selectedIndividual';
  static const hasAppRunBeforeKey = 'hasAppRunBefore';
  static const backgroundServiceKey = 'backgroundServiceKey';
  static const boundaryRefetchInKey = 'boundaryRefetchInKey';
  static const actionsListkey = 'actionsListkey';
  static const isAppInActiveKey = 'isAppInActiveKey';
  static const manualSyncKey = 'manualSyncKey';
  static const selectedProjectTypeKey = 'selectedProjectType';
  static const dbEncryptionKeyKey = 'dbEncryptionKey';
  static const refusedEditsKey = 'refusedEdits';
  static const currentFaceUserIdKey = 'currentFaceUserId';
  static const faceEnrollmentCompleteKey = 'faceEnrollmentComplete';
  static const isFaceGatePassedKey = 'isFaceGatePassed';
  static const lastReVerificationScheduleKey = 'lastReVerificationSchedule';
  static const userVsDeviceTokenMapKey = 'userVsDeviceTokenMapKey';
  static const deviceSwitchReasonKey = 'deviceSwitchReasonKey';
  static const existingDeviceTokenKey = 'existingDeviceTokenKey';

  // SECURITY: Use EncryptedSharedPreferences (Android Keystore-backed AES-256)
  // explicitly. Without this option some older flutter_secure_storage versions
  // fall back to a less-secure KeyStore-only mechanism.
  final storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static LocalSecureStore get instance => _instance;
  static final LocalSecureStore _instance = LocalSecureStore._();

  LocalSecureStore._();

  Future<String?> get accessToken {
    return storage.read(key: accessTokenKey);
  }

  Future<String?> get refreshToken {
    return storage.read(key: refreshTokenKey);
  }

  Future<bool> get isBackgroundSerivceRunning async {
    final hasRun = await storage.read(key: backgroundServiceKey);

    switch (hasRun) {
      case 'true':
        return true;
      default:
        return false;
    }
  }

  Future<UserRequestModel?> get userRequestModel async {
    final userBody = await storage.read(key: userObjectKey);
    if (userBody == null) return null;

    try {
      final user = UserRequestModel.fromJson(json.decode(userBody));

      return user;
    } catch (_) {
      return null;
    }
  }

  Future<String?> get userIndividualId async {
    final individualId = await storage.read(key: selectedIndividualKey);
    if (individualId == null) return null;

    try {
      final user = individualId;

      return user;
    } catch (_) {
      return null;
    }
  }

  Future<ProjectModel?> get selectedProject async {
    final projectString = await storage.read(key: selectedProjectKey);
    if (projectString == null) return null;

    try {
      final project = ProjectModelMapper.fromMap(json.decode(projectString));

      return project;
    } catch (_) {
      return null;
    }
  }

  Future<ProjectType?> get selectedProjectType async {
    final projectBody = await storage.read(key: selectedProjectTypeKey);
    if (projectBody == null) return null;

    try {
      final projectType = ProjectType.fromJson(json.decode(projectBody));

      return projectType;
    } catch (_) {
      return null;
    }
  }

  Future<bool> get isAppInActive async {
    final hasRun = await storage.read(key: isAppInActiveKey);

    switch (hasRun) {
      case 'true':
        return true;
      default:
        return false;
    }
  }

  Future<bool> get isManualSyncRunning async {
    final hasRun = await storage.read(key: manualSyncKey);

    switch (hasRun) {
      case 'true':
        return true;
      default:
        return false;
    }
  }

  Future<RoleActionsWrapperModel?> get savedActions async {
    final actionsListString = await storage.read(key: actionsListkey);
    if (actionsListString == null) return null;

    try {
      final actions =
          RoleActionsWrapperModel.fromJson(json.decode(actionsListString));

      return actions;
    } catch (_) {
      return null;
    }
  }

  Future<bool> get boundaryRefetched async {
    final isboundaryRefetchRequired =
        await storage.read(key: boundaryRefetchInKey);

    switch (isboundaryRefetchRequired) {
      case 'true':
        return false;
      default:
        return true;
    }
  }

  Future<String?> getDeviceToken(String username) async {
    final userTokenMapString = await storage.read(key: userVsDeviceTokenMapKey);

    if (userTokenMapString == null) return null;

    try {
      Map<String, dynamic> userTokenMap = json.decode(userTokenMapString);

      return userTokenMap[username] != null
          ? userTokenMap[username] as String
          : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> setUserDeviceToken(String deviceToken) async {
    final userBody = await storage.read(key: userObjectKey);
    if (userBody == null) return;

    try {
      final user = UserRequestModel.fromJson(json.decode(userBody));
      if (user.userName == null) return;
      final userTokenMapString =
          await storage.read(key: userVsDeviceTokenMapKey);

      Map<String, dynamic> userTokenMap = {};
      if (userTokenMapString != null) {
        try {
          userTokenMap = json.decode(userTokenMapString);
        } catch (_) {}
      }

      userTokenMap[user.userName!] = deviceToken;

      await storage.write(
        key: userVsDeviceTokenMapKey,
        value: json.encode(userTokenMap),
      );
    } catch (_) {
      return;
    }
  }

  Future<String?> get deviceSwitchReason async {
    final reason = await storage.read(key: deviceSwitchReasonKey);
    return reason;
  }

  Future<void> setDeviceSwitchReason(String deviceSwitchReason) async {
    await storage.write(
      key: deviceSwitchReasonKey,
      value: deviceSwitchReason,
    );
  }

  Future<void> deleteDeviceSwitchReason() async {
    await storage.delete(
      key: deviceSwitchReasonKey,
    );
  }

  Future<String?> get existingDeviceToken async {
    final token = await storage.read(key: existingDeviceTokenKey);
    return token;
  }

  Future<void> setExistingDeviceToken(String existingDeviceToken) async {
    await storage.write(
      key: existingDeviceTokenKey,
      value: existingDeviceToken,
    );
  }

  Future<void> deleteExistingDeviceToken() async {
    await storage.delete(
      key: existingDeviceTokenKey,
    );
  }

  Future<void> setSelectedProject(ProjectModel projectModel) async {
    await storage.write(
      key: selectedProjectKey,
      value: projectModel.toJson(),
    );
  }

  Future<void> setSelectedProjectType(ProjectType? projectType) async {
    await storage.write(
      key: selectedProjectTypeKey,
      value: json.encode(projectType),
    );
  }

  Future<void> setSelectedIndividual(String? individualId) async {
    await storage.write(
      key: selectedIndividualKey,
      value: individualId,
    );
  }

  // Note TO the app  as Trigger Manual Sync or Not
  Future<void> setManualSyncTrigger(bool isManualSync) async {
    await storage.write(
      key: manualSyncKey,
      value: isManualSync.toString(),
    );
  }

  Future<void> setAuthCredentials(AuthModel model) async {
    await storage.write(key: accessTokenKey, value: model.accessToken);
    await storage.write(key: refreshTokenKey, value: model.refreshToken);
    await storage.write(
      key: userObjectKey,
      value: json.encode(model.userRequestModel),
    );
  }

  Future<void> setBoundaryRefetch(bool isboundaryRefetch) async {
    await storage.write(
      key: boundaryRefetchInKey,
      value: isboundaryRefetch.toString(),
    );
  }

  Future<void> setRoleActions(RoleActionsWrapperModel actions) async {
    await storage.write(
      key: actionsListkey,
      value: json.encode(actions),
    );
  }

  Future<void> setBackgroundService(bool isRunning) async {
    await storage.write(key: backgroundServiceKey, value: isRunning.toString());
  }

  Future<void> setHasAppRunBefore(bool hasRunBefore) async {
    await storage.write(key: hasAppRunBeforeKey, value: '$hasRunBefore');
  }

  // Note TO the app is in closed state or not
  Future<void> setAppInActive(bool isRunning) async {
    await storage.write(key: isAppInActiveKey, value: isRunning.toString());
  }

  Future<bool> get hasAppRunBefore async {
    final hasRun = await storage.read(key: hasAppRunBeforeKey);

    switch (hasRun) {
      case 'true':
        return true;
      default:
        return false;
    }
  }

  Future<void> deleteAll() async {
    // Preserve the database encryption key before deleting all
    final encryptionKey = await storage.read(key: dbEncryptionKeyKey);
    final userTokenMapString = await storage.read(key: userVsDeviceTokenMapKey);
    // The worker can log out before reading this message.
    final refusedEdits = await storage.read(key: refusedEditsKey);

    await storage.deleteAll();

    // Restore the encryption key if it existed
    if (encryptionKey != null) {
      await storage.write(key: dbEncryptionKeyKey, value: encryptionKey);
    }
    if (refusedEdits != null) {
      await storage.write(key: refusedEditsKey, value: refusedEdits);
    }
    if (userTokenMapString != null) {
      await storage.write(
        key: userVsDeviceTokenMapKey,
        value: userTokenMapString,
      );
    }
  }

  /*Sets the bool value of project setup as true once project data is downloaded*/
  Future<void> setProjectSetUpComplete(String key, bool value) async {
    await storage.write(
      key: key,
      value: value.toString(),
    );
  }

  /*Checks for project data loaded or not*/
  Future<bool> isProjectSetUpComplete(String projectId) async {
    final isProjectSetUpComplete = await storage.read(key: projectId);

    switch (isProjectSetUpComplete) {
      case 'true':
        return true;
      default:
        return false;
    }
  }

  /// Generates a cryptographically secure random encryption key for the database.
  /// Returns a 32-character hex string (128-bit key).
  String _generateEncryptionKey() {
    final random = Random.secure();
    final values = List<int>.generate(32, (i) => random.nextInt(256));
    return values.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  // ── Face Auth accessors ──

  Future<String?> get currentFaceUserId {
    return storage.read(key: currentFaceUserIdKey);
  }

  Future<void> setCurrentFaceUserId(String? userId) async {
    if (userId == null) {
      await storage.delete(key: currentFaceUserIdKey);
    } else {
      await storage.write(key: currentFaceUserIdKey, value: userId);
    }
  }

  Future<bool> get isFaceEnrollmentComplete async {
    final value = await storage.read(key: faceEnrollmentCompleteKey);
    return value == 'true';
  }

  Future<void> setFaceEnrollmentComplete(bool complete) async {
    await storage.write(
      key: faceEnrollmentCompleteKey,
      value: complete.toString(),
    );
  }

  Future<bool> get isFaceGatePassed async {
    final value = await storage.read(key: isFaceGatePassedKey);
    return value == 'true';
  }

  Future<void> setFaceGatePassed(bool passed) async {
    await storage.write(key: isFaceGatePassedKey, value: passed.toString());
  }

  Future<String?> get lastReVerificationSchedule {
    return storage.read(key: lastReVerificationScheduleKey);
  }

  Future<void> setLastReVerificationSchedule(String schedule) async {
    await storage.write(key: lastReVerificationScheduleKey, value: schedule);
  }

  /// Gets the database encryption key from secure storage.
  /// If no key exists, generates and stores a new one.
  Future<String> getOrCreateDbEncryptionKey() async {
    String? key = await storage.read(key: dbEncryptionKeyKey);
    if (key == null) {
      key = _generateEncryptionKey();
      await storage.write(key: dbEncryptionKeyKey, value: key);
    }
    return key;
  }
}
