import 'package:flutter/foundation.dart';

/// A tap on a forms-engine button whose page or field config switches
/// tracking on.
@immutable
class FormTap {
  const FormTap({
    required this.widget,
    required this.format,
    required this.button,
    this.properties = const {},
  });

  /// The name: `analytics.id`, else the page name (page buttons) or
  /// `page.field` (field buttons).
  final String widget;

  /// [FormsEngineEvents.pageFormat] or [FormsEngineEvents.fieldFormat].
  final String format;

  /// Which button was tapped, e.g. `next`, `alert_primary`, `gps_save`.
  final String button;

  /// `analytics.properties` from the config, plus `button` and any details
  /// of the tap (e.g. `tab_index`).
  final Map<String, Object?> properties;
}

/// Reports taps on forms-engine buttons, so the app can send them to
/// telemetry without this package depending on a telemetry library.
///
/// A page's buttons are reported only when the page config has
/// `"analytics": { "track": true }`; a field's buttons (GPS, scanner,
/// multi-entity tabs) only when the field config has it:
/// ```json
/// { "page": "householdLocation", "actionLabel": "SAVE",
///   "analytics": { "track": true, "id": "save_location" } }
///
/// { "page": "householdLocation",
///   "analytics": { "track": true, "buttons": ["next", "alert_primary"] } }
///
/// { "fieldName": "latLng", "format": "latLng",
///   "analytics": { "track": true, "id": "household_gps" } }
/// ```
/// `buttons` (optional) limits which of the page's or field's buttons are
/// reported. Without the block, or with `"track": false`, nothing is
/// reported.
class FormsEngineEvents {
  FormsEngineEvents._();

  /// `format` of a page button (Next/Submit, secondary, popup buttons).
  static const pageFormat = 'formPage';

  /// `format` of a field button (GPS, scanner, multi-entity tab).
  static const fieldFormat = 'formField';

  // Button names, sent as the `button` property. `tab` (multi-entity
  // page tab) also sends `tab_index`.
  static const next = 'next';
  static const submit = 'submit';
  static const secondary = 'secondary';
  static const alertPrimary = 'alert_primary';
  static const alertSecondary = 'alert_secondary';
  static const secondaryAlertPrimary = 'secondary_alert_primary';
  static const secondaryAlertSecondary = 'secondary_alert_secondary';
  static const gpsCapture = 'gps_capture';
  static const gpsSave = 'gps_save';
  static const scan = 'scan';
  static const rescan = 'rescan';
  static const editCodes = 'edit_codes';
  static const tab = 'tab';

  /// Receives each tracked tap. Null (the default) reports nothing.
  static void Function(FormTap tap)? onTap;

  /// Called at the start of a page button's tap, before it acts.
  /// [analytics] is the page's `analytics` block, [page] its name.
  /// [details] are sent with the tap, e.g. `tab_index`.
  static void pageButtonTapped({
    required Map<String, dynamic>? analytics,
    required String? page,
    required String button,
    Map<String, Object?> details = const {},
  }) =>
      _report(
        analytics: analytics,
        defaultName: page,
        format: pageFormat,
        button: button,
        details: details,
      );

  /// Called at the start of a field button's tap, before it acts.
  /// [analytics] is the field's `analytics` block. [field] is the field
  /// name, [page] (optional) its page; the default name is `page.field`.
  static void fieldButtonTapped({
    required Map<String, dynamic>? analytics,
    required String? field,
    String? page,
    required String button,
    Map<String, Object?> details = const {},
  }) =>
      _report(
        analytics: analytics,
        defaultName: _join(page, field),
        format: fieldFormat,
        button: button,
        details: details,
      );

  /// The tap to report, or null when the button is not tracked or has no
  /// name.
  @visibleForTesting
  static FormTap? getFormTap({
    required Map<String, dynamic>? analytics,
    required String? defaultName,
    required String format,
    required String button,
    Map<String, Object?> details = const {},
  }) {
    if (analytics == null || analytics['track'] != true) return null;

    final buttons = analytics['buttons'];
    if (buttons is List && !buttons.contains(button)) return null;

    final widget = _firstText([analytics['id'], defaultName]);
    if (widget == null) return null;

    final fixed = analytics['properties'];
    return FormTap(
      widget: widget,
      format: format,
      button: button,
      properties: {
        if (fixed is Map)
          for (final entry in fixed.entries)
            if (entry.key is String) entry.key as String: entry.value,
        ...details,
        'button': button,
      },
    );
  }

  // ------------------------- Private Methods -------------------------

  /// Never throws: a failing listener must not break the tap.
  static void _report({
    required Map<String, dynamic>? analytics,
    required String? defaultName,
    required String format,
    required String button,
    Map<String, Object?> details = const {},
  }) {
    final onTapLocalCopy = onTap;
    if (onTapLocalCopy == null || analytics == null) return;

    try {
      final tap = getFormTap(
        analytics: analytics,
        defaultName: defaultName,
        format: format,
        button: button,
        details: details,
      );
      if (tap != null) onTapLocalCopy(tap);
    } catch (e) {
      if (kDebugMode) debugPrint('FormsEngineEvents: tap not reported: $e');
    }
  }

  static String? _join(String? page, String? field) {
    final parts = [page, field]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty);
    return parts.isEmpty ? null : parts.join('.');
  }

  static String? _firstText(List<Object?> candidates) {
    for (final value in candidates) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}
