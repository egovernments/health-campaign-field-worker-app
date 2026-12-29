import 'package:flutter/foundation.dart';

import 'telemetry_provider.dart';

/// Sends events through a [TelemetryProvider].
///
/// Does: switch sending on and off; remember the user and common properties
/// until [start]; drop personal-looking keys and unsupported values; catch
/// every provider error, so no call ever throws.
/// Does not: know about screens, modules or tracking rules (that is
/// `ScreenTracker` and `TrackingPolicy`); get called by app code directly
/// (the app uses `DigitTelemetry.instance`).
///
/// Rules every caller relies on:
/// - Calls made while stopped are dropped, except [identify] and
///   [setSuperProperties], which are remembered and applied on [start].
/// - Super properties outlive [reset] (logout), except those set with
///   `clearOnReset`, which belong to the logged-in user.
/// - Property values are labels only (module, screen, label key, counts).
///   Never pass beneficiary IDs, names, phone numbers or typed form values.
///
/// Provider-independent work happens here, once for every tool:
/// - remembering identity and super properties until [start]
/// - dropping properties that look like personal data, and values that are
///   not a [String], [num] or [bool]
/// - catching every provider error
class TelemetrySender {
  TelemetrySender(this._provider);

  final TelemetryProvider _provider;

  bool _enabled = false;
  String? _userId;
  TelemetryProperties? _userProperties;
  final TelemetryProperties _superProperties = {};

  /// Keys of [_superProperties] forgotten at [reset] (set with
  /// `clearOnReset`).
  final Set<String> _clearedOnReset = {};

  /// Key parts (split on `_`) that mark personal data. A key containing any
  /// of them is never sent, whatever the caller passes.
  static const _personalParts = {
    'phone',
    'mobile',
    'email',
    'address',
    'dob',
    'birth',
    'birthdate',
    'aadhaar',
    'password',
    'token',
    'otp',
  };

  /// Whole keys that name a person (`flow_name` or `screen_name` are fine).
  static const _personalKeys = {
    'name',
    'first_name',
    'last_name',
    'given_name',
    'family_name',
    'full_name',
    'head_name',
    'user_name',
    'username',
    'beneficiary_name',
    'individual_name',
  };

  @visibleForTesting
  static bool isPersonalKey(String key) {
    final lower = key.toLowerCase();
    if (_personalKeys.contains(lower)) return true;
    return lower.split(RegExp(r'[_\-. ]')).any(_personalParts.contains);
  }

  /// Longest text value sent; longer text is cut.
  static const maxTextLength = 200;

  /// Whether events are being sent right now: configured and started.
  bool get isEnabled => _enabled;

  /// Starts sending events. Calling it again while started does nothing.
  Future<void> start() async {
    if (_enabled || !_safeIsConfigured) return;
    await _safely(() async {
      await _provider.start();
      _enabled = true;
      if (_superProperties.isNotEmpty) {
        await _provider.register(Map.of(_superProperties));
      }
      final userId = _userId;
      if (userId != null) await _provider.identify(userId, _userProperties);
    });
  }

  /// Stops sending events.
  Future<void> stop() async {
    if (!_enabled) return;
    _enabled = false;
    await _safely(_provider.stop);
  }

  /// Ties the following events to the logged-in user. [userId] must be an
  /// opaque ID (the user UUID), never a name or phone number.
  Future<void> identify(String userId, {TelemetryProperties? properties}) {
    _userId = userId;
    _userProperties = clean(properties);
    if (!_enabled) return Future.value();
    return _safely(() => _provider.identify(userId, _userProperties));
  }

  /// Forgets the current user. Called on logout.
  ///
  /// Tools such as PostHog also drop every super property on reset, so the
  /// ones that outlive the user (tenant, app version, device, connectivity)
  /// are set again right after it. Those set with `clearOnReset` (e.g. the
  /// campaign) are forgotten; the app sets them again for the next user.
  Future<void> reset() {
    _userId = null;
    _userProperties = null;
    _clearedOnReset
      ..forEach(_superProperties.remove)
      ..clear();
    if (!_enabled) return Future.value();
    return _safely(() async {
      await _provider.reset();
      if (_superProperties.isNotEmpty) {
        await _provider.register(Map.of(_superProperties));
      }
    });
  }

  /// Records that [name] is now the screen on top.
  Future<void> screen(String name, {TelemetryProperties? properties}) {
    if (!_enabled) return Future.value();
    return _safely(() => _provider.screen(name, clean(properties)));
  }

  /// Records one occurrence of [event].
  Future<void> track(String event, {TelemetryProperties? properties}) {
    if (!_enabled) return Future.value();
    return _safely(() => _provider.capture(event, clean(properties)));
  }

  /// Adds [properties] to every later event, e.g. campaign and tenant.
  /// Keys already set are overwritten; other keys are kept.
  ///
  /// They outlive [reset] (logout) unless [clearOnReset] is true: use it for
  /// properties of the logged-in user's session, such as the campaign.
  Future<void> setSuperProperties(
    TelemetryProperties properties, {
    bool clearOnReset = false,
  }) async {
    final cleaned = clean(properties) ?? const {};
    _superProperties.addAll(cleaned);
    if (clearOnReset) {
      _clearedOnReset.addAll(cleaned.keys);
    } else {
      _clearedOnReset.removeAll(cleaned.keys);
    }
    if (!_enabled || cleaned.isEmpty) return;
    await _safely(() => _provider.register(cleaned));
  }

  /// [properties] without personal-looking keys or unsupported values, with
  /// long text cut to [maxTextLength].
  @visibleForTesting
  static TelemetryProperties? clean(TelemetryProperties? properties) {
    if (properties == null) return null;
    final cleaned = <String, Object>{};
    for (final entry in properties.entries) {
      if (isPersonalKey(entry.key)) continue;
      final value = entry.value;
      if (value is String) {
        cleaned[entry.key] = value.length > maxTextLength
            ? value.substring(0, maxTextLength)
            : value;
      } else if (value is num || value is bool) {
        cleaned[entry.key] = value;
      }
    }
    return cleaned;
  }

  bool get _safeIsConfigured {
    try {
      return _provider.isConfigured;
    } catch (_) {
      return false;
    }
  }

  Future<void> _safely(Future<void> Function() call) async {
    try {
      await call();
    } catch (error) {
      debugPrint('Telemetry (${_provider.name}) call failed: $error');
    }
  }
}
