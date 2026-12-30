import 'dart:convert';

import 'package:digit_flow_builder/flow_builder.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/remote/mdms.dart';
import '../models/entities/mdms_master_enums.dart';
import '../models/entities/mdms_module_enums.dart';

/// Downloads the MDMS records that map submitted forms to entities (one record
/// per config, e.g. `stockReceipt`), keeps a combined copy on the phone, and
/// passes the mappings to the flow builder through [TransformerConfigRegistry].
class TransformerConfigStore {
  TransformerConfigStore._();

  static final TransformerConfigStore instance = TransformerConfigStore._();

  /// SharedPreferences key of the saved configs.
  static const String _prefsKey = 'app_transformer_config';

  bool get isLoaded => TransformerConfigRegistry.isLoaded;

  /// Loads the saved configs at app start, so forms can be saved offline.
  Future<void> loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return;

      final configs = _validConfigs(json.decode(raw));
      if (configs != null) TransformerConfigRegistry.setConfig(configs);
    } catch (e) {
      debugPrint('Saved transformer config could not be loaded: $e');
    }
  }

  /// Downloads all records in one call, saves them and starts using them.
  /// Throws when they can't be downloaded, there are none, or any is invalid;
  /// the saved copy and the mappings in use then stay unchanged.
  Future<void> download(
    MdmsRepository repository, {
    required String apiEndPoint,
    required String tenantId,
  }) async {
    final records = await repository.searchMDMS(
      apiEndPoint,
      tenantId: tenantId,
      schemaCode:
          '${ModuleEnums.hcmAdminConsole.toValue()}.${MasterEnums.transformerConfig.toValue()}',
    );
    await _save(records);
  }

  Future<void> _save(List<dynamic> records) async {
    final configs = _validConfigs(_combine(records));
    if (configs == null) {
      throw const FormatException('Transformer config is missing or invalid');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, json.encode(configs));
    TransformerConfigRegistry.setConfig(configs);
  }

  /// Combines the records into one map, keyed by each record's `name`. Null
  /// when a record has no name.
  Map<String, dynamic>? _combine(List<dynamic> records) {
    final configs = <String, dynamic>{};
    for (final record in records) {
      final name = record is Map ? record['name'] : null;
      if (name is! String || name.isEmpty) return null;
      configs[name] = Map<String, dynamic>.from(record)..remove('name');
    }
    return configs;
  }

  /// [configs] when it is a valid map of config name to config, otherwise
  /// null. Every config needs `models`, and every model needs `mappings`.
  Map<String, dynamic>? _validConfigs(dynamic configs) {
    if (configs is! Map<String, dynamic> || configs.isEmpty) return null;

    for (final config in configs.values) {
      final models = config is Map ? config['models'] : null;
      if (models is! Map || models.isEmpty) return null;
      if (models.values.any((m) => m is! Map || m['mappings'] is! Map)) {
        return null;
      }
    }
    return configs;
  }
}
