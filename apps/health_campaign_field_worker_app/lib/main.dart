import 'dart:io';
import 'dart:ui';

import 'package:digit_data_model/data/local_store/sql_store/sql_store.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/utils/app_logger.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:isar/isar.dart';
import 'package:jailbreak_root_detection/jailbreak_root_detection.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app.dart';
import 'app_security.dart';
import 'blocs/app_bloc_observer.dart';
import 'notification_service.dart';
import 'data/local_store/app_shared_preferences.dart';
import 'data/local_store/secure_store/secure_store.dart';
import 'data/remote_client.dart';
import 'pages/error_boundary.dart';
import 'router/app_router.dart';
import 'telemetry/telemetry_setup.dart';
import 'utils/background_service.dart';
import 'utils/device_id_service.dart';
import 'utils/environment_config.dart';
import 'utils/transformer_config_store.dart';
import 'utils/utils.dart';
import 'widgets/db_error_handler.dart';

late LocalSqlDataStore _sql;
late Dio _dio;
late Isar _isar;
int i = 0;

void main() async {
  final startClock = Stopwatch()..start();
  WidgetsFlutterBinding.ensureInitialized();

  DartPluginRegistrant.ensureInitialized();

  await initializeAllMappers();
  final info = await PackageInfo.fromPlatform();
  setupErrorWidget();

  Bloc.observer = AppBlocObserver();
  await AppSharedPreferences().init();
  if (AppSharedPreferences().isFirstLaunch) {
    AppLogger.instance.info('App Launched First Time', title: 'main');
    await AppSharedPreferences().appLaunchedFirstTime();
    await LocalSecureStore.instance.deleteAll();
  }

  await TransformerConfigStore.instance.loadSaved();

  await envConfig.initialize();
  AppSecurity.instance.setSecurityLevel = _securityLevelForEnv(
    envConfig.variables.envType,
  );

  // Security checks - enforce exit only in production environment
  if (!kDebugMode) {
    try {
      final issues = await JailbreakRootDetection.instance.checkForIssues;
      if (issues.isNotEmpty) {
        debugPrint('Security warning: ${issues.join(', ')}');
        if (envConfig.variables.envType == EnvType.prod) {
          exit(0);
        }
      }
    } catch (e) {
      debugPrint('Security check failed: $e');
    }
  }
  WidgetsBinding.instance.addObserver(AppLifecycleObserver());
  if (envConfig.variables.envType == EnvType.prod) {
    try {
      await DioClient().enableSSLPinning();
    } catch (e) {
      debugPrint('SSL pinning failed: $e');
    }
  }
  _dio = DioClient().dio;

  DigitUi.instance.initThemeComponents();
  await Constants().initialize(info.version);
  _isar = await Constants().isar;

  // Initialize encrypted database
  final encryptionKey =
      await LocalSecureStore.instance.getOrCreateDbEncryptionKey();

  // Migrate existing unencrypted database to encrypted (if needed)
  final migrationResult =
      await LocalSqlDataStore.migrateToEncrypted(encryptionKey);

  // Handle key mismatch - show error and delete database
  if (migrationResult == DatabaseMigrationResult.keyMismatch) {
    runApp(DatabaseErrorApp(
      onRetry: () async {
        // Delete the inaccessible database
        await LocalSqlDataStore.deleteDatabase();
        // Clear secure storage to reset encryption key
        await LocalSecureStore.instance.deleteAll();
        // Restart the app - user needs to manually restart
      },
    ));
    return;
  }

  // Create the encrypted database instance
  _sql = LocalSqlDataStore(encryptionKey: encryptionKey);

  await initializeService(_dio, _isar);

  // Register FCM background message handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Unique device ID, sent with every telemetry event (null: left out).
  final deviceId = await AndroidDeviceIdService().getDeviceId();

  // Telemetry wiring; it starts when the app config's switch is on
  // (TelemetrySetup.onConfigLoaded).
  final telemetrySetup = await TelemetrySetup.initialize(
    host: envConfig.variables.posthogHost,
    apiKey: envConfig.variables.posthogApiKey,
    commonProperties: {
      'tenant_id': envConfig.variables.tenantId,
      'app_env': envConfig.variables.envType.name,
      'app_version': info.version,
      if (deviceId != null) 'device_id': deviceId,
    },
    startClock: startClock,
  );

  runApp(MainApplication(
    appRouter: AppRouter(),
    isar: _isar,
    client: _dio,
    sql: _sql,
    telemetrySetup: telemetrySetup,
  ));


}

// Default every env to low. enableSSLPinning() only activates at medium+,
// and the bundled cert doesn't match the current server, so any bump above
// low breaks HTTPS. Flip a specific case here (e.g. prod → high) once the
// cert story is sorted per env.
AppSecurityLevel _securityLevelForEnv(EnvType env) {
  switch (env) {
    case EnvType.prod:
    case EnvType.uat:
    case EnvType.demo:
    case EnvType.dev:
    case EnvType.qa:
      return AppSecurityLevel.low;
  }
}

class AppLifecycleObserver extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    super.didChangeAppLifecycleState(state);
    final localSecureStore = LocalSecureStore.instance;
    if (state == AppLifecycleState.paused) {
      setBgRunning(true);
      // Stop the background service when the app is terminated
    } else if (state == AppLifecycleState.resumed) {
      // Stop the background service when the app is terminated
      setBgRunning(false);
      final isRunning = await FlutterBackgroundService().isRunning();
      final localSecureStore = LocalSecureStore.instance,
          isBgRunning = await localSecureStore.isBackgroundSerivceRunning;
      if (!isRunning && isBgRunning) {}
    }
  }
}
