/// Holds the transformer config downloaded from MDMS: the mappings that turn a
/// submitted form into entities, keyed by config name (e.g. `stockReceipt`).
///
/// The app downloads and saves the config; this class only keeps it in memory
/// for the FETCH_TRANSFORMER_CONFIG and REVERSE_TRANSFORM actions.
class TransformerConfigRegistry {
  static Map<String, dynamic> _configs = const {};

  /// Replaces all entries.
  static void setConfig(Map<String, dynamic> configs) => _configs = configs;

  static Map<String, dynamic>? getByName(String? name) =>
      _configs[name] as Map<String, dynamic>?;

  static Map<String, dynamic> get configs => _configs;

  static bool get isLoaded => _configs.isNotEmpty;
}
