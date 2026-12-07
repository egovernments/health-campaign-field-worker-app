// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'property_schema.freezed.dart';
part 'property_schema.g.dart';

@freezed
class PropertySchema with _$PropertySchema {
  @JsonSerializable(
    explicitToJson: true,
    includeIfNull: false,
  )
  const factory PropertySchema({
    @JsonKey(
      name: 'type',
      unknownEnumValue: PropertySchemaType.string,
    )
    required PropertySchemaType type,
    bool? readOnly,
    bool? displayOnly,
    bool? hidden,
    Map<String, PropertySchema>? properties,
    List<Option>? enums,
    String? schemaCode,
    bool? systemDate,
    bool? charCount,
    @JsonKey(
      name: 'format',
      unknownEnumValue: PropertySchemaFormat.text,
    )
    PropertySchemaFormat? format,
    @JsonKey(fromJson: _stringOrNull) final String? startDate,
    @JsonKey(fromJson: _stringOrNull) final String? endDate,
    @JsonKey(fromJson: _intOrNull) int? minValue,
    @JsonKey(fromJson: _intOrNull) int? maxValue,
    @JsonKey(fromJson: _intOrNull) int? minLength,
    @JsonKey(fromJson: _intOrNull) int? maxLength,
    @JsonKey(fromJson: _intOrNull) int? min,
    @JsonKey(fromJson: _intOrNull) int? max,
    String? helpText,
    String? tooltip,
    String? prefixText,
    String? suffixText,
    String? innerLabel,
    String? label,
    // Auto-capitalization for text inputs: "words" capitalizes the first
    // letter of every word as the user types
    String? textCapitalization,
    bool? isMultiSelect,
    dynamic value,
    DisplayBehavior? displayBehavior,
    Map<String, dynamic>? conditions,
    double? order,
    String? actionLabel,
    String? description,
    List<ValidationRule>? validations,
    bool? includeInForm,
    bool? includeInSummary,
    @JsonKey(fromJson: _navigateToConfigOrNull) NavigateToConfig? navigateTo,
    @JsonKey(fromJson: _visibilityConditionOrNull)
    VisibilityCondition? visibilityCondition,
    @JsonKey(fromJson: _conditionalNavigateListOrNull)
    List<ConditionalNavigateTo>? conditionalNavigateTo,
    // New: AutoFillCondition list
    @JsonKey(fromJson: _autoFillConditionListOrNull)
    List<AutoFillCondition>? autoFillCondition,
    @JsonKey(fromJson: _showAlertOrNull) ShowAlertPopUp? showAlertPopUp,
    // Secondary action alert popup (e.g., for reject confirmation with comment)
    @JsonKey(fromJson: _showSecondaryAlertOrNull)
    ShowSecondaryAlertPopUp? showSecondaryAlertPopUp,
    // Multi-entity tab configuration
    @JsonKey(fromJson: _multiEntityConfigOrNull)
    MultiEntityConfig? multiEntityConfig,
    // Screenshot protection for this page
    bool? preventScreenCapture,
    // Submit condition for pages - when true, form submits directly instead of navigating to next page
    @JsonKey(fromJson: _visibilityConditionOrNull)
    VisibilityCondition? submitCondition,
    // Secondary action button label (e.g., "Decline" button alongside "Accept")
    String? secondaryActionLabel,
    // Comparison config for scanner fields - enables duplicate detection against historical data
    @JsonKey(fromJson: _comparisonConfigOrNull)
    ComparisonConfig? comparisonConfig,
    // Named placeholder substitution for labels (e.g., {ID}, {NAME})
    @JsonKey(fromJson: _labelPlaceHoldersOrNull)
    List<LabelPlaceHolder>? labelPlaceHolders,
    // Named placeholder substitution for descriptions
    @JsonKey(fromJson: _labelPlaceHoldersOrNull)
    List<LabelPlaceHolder>? descriptionPlaceHolders,
    // Render page label/description outside the card (before it)
    bool? showLabelOutsideCard,
    // latLng fields: capture time after which Save is enabled whatever the accuracy
    @JsonKey(fromJson: _popupTimerOrNull) PopupTimer? popupTimer,
    // Tap tracking for this page's or field's buttons, e.g.
    // { "track": true, "id": "save_location", "buttons": ["next"] }.
    // Read by FormsEngineEvents; no block = not tracked.
    Map<String, dynamic>? analytics,
  }) = _PropertySchema;

  factory PropertySchema.fromJson(Map<String, dynamic> json) =>
      _$PropertySchemaFromJson(json);
}

@freezed
class ValidationRule with _$ValidationRule {
  const factory ValidationRule({
    required String type,
    dynamic value,
    String? message,
  }) = _ValidationRule;

  factory ValidationRule.fromJson(Map<String, dynamic> json) =>
      _$ValidationRuleFromJson(json);
}

@freezed
class Option with _$Option {
  const factory Option({
    required String code,
    required String name,
  }) = _Option;

  factory Option.fromJson(Map<String, dynamic> json) => _$OptionFromJson(json);
}

@freezed
class DisplayBehavior with _$DisplayBehavior {
  const factory DisplayBehavior({
    required FormulaBehavior behavior,
    List<String>? oneOf,
    List<String>? allOf,
  }) = _DisplayBehavior;

  factory DisplayBehavior.fromJson(Map<String, dynamic> json) =>
      _$DisplayBehaviorFromJson(json);
}

@freezed
class NavigateToConfig with _$NavigateToConfig {
  const factory NavigateToConfig({
    required String type, // "template" or "form"
    required String name, // route name or form name
  }) = _NavigateToConfig;

  factory NavigateToConfig.fromJson(Map<String, dynamic> json) =>
      _$NavigateToConfigFromJson(json);
}

@freezed
class VisibilityCondition with _$VisibilityCondition {
  const factory VisibilityCondition({
    required List<VisibilityExpression> expression,
  }) = _VisibilityCondition;

  factory VisibilityCondition.fromJson(Map<String, dynamic> json) =>
      _$VisibilityConditionFromJson(json);
}

@freezed
class VisibilityExpression with _$VisibilityExpression {
  const factory VisibilityExpression({
    required String condition,
  }) = _VisibilityExpression;

  factory VisibilityExpression.fromJson(Map<String, dynamic> json) =>
      _$VisibilityExpressionFromJson(json);
}

@freezed
class ConditionalNavigateTo with _$ConditionalNavigateTo {
  const factory ConditionalNavigateTo({
    required String condition,
    required NavigateToConfig navigateTo,
  }) = _ConditionalNavigateTo;

  factory ConditionalNavigateTo.fromJson(Map<String, dynamic> json) =>
      _$ConditionalNavigateToFromJson(json);
}

@freezed
class AutoFillCondition with _$AutoFillCondition {
  const factory AutoFillCondition({
    required String expression,
    required dynamic value, // could be a string, number, template, etc.
  }) = _AutoFillCondition;

  factory AutoFillCondition.fromJson(Map<String, dynamic> json) =>
      _$AutoFillConditionFromJson(json);
}

@freezed
class ShowAlertPopUp with _$ShowAlertPopUp {
  const factory ShowAlertPopUp({
    required String title,
    String? description, // optional
    required String primaryActionLabel,
    required String secondaryActionLabel,
    List<AlertCondition>? conditions, // optional
  }) = _ShowAlertPopUp;

  factory ShowAlertPopUp.fromJson(Map<String, dynamic> json) =>
      _$ShowAlertPopUpFromJson(json);
}

@freezed
class PopupTimer with _$PopupTimer {
  const PopupTimer._();

  const factory PopupTimer({
    @JsonKey(fromJson: _boolOrNull) bool? enabled,
    @JsonKey(fromJson: _timerPartOrNull) int? minutes,
    @JsonKey(fromJson: _timerPartOrNull) int? seconds,
  }) = _PopupTimer;

  factory PopupTimer.fromJson(Map<String, dynamic> json) =>
      _$PopupTimerFromJson(json);

  /// Null when the timer is switched off. The console toggle defaults to on
  /// and isn't always saved, so a missing `enabled` counts as on.
  Duration? get duration => enabled == false
      ? null
      : Duration(minutes: minutes ?? 0, seconds: seconds ?? 0);
}

@freezed
class ShowSecondaryAlertPopUp with _$ShowSecondaryAlertPopUp {
  const factory ShowSecondaryAlertPopUp({
    required String title,
    String? description,
    required String primaryActionLabel,
    required String secondaryActionLabel,
    List<AlertCondition>? conditions,
    // Body fields for form inputs inside the popup (e.g., mandatory comment)
    List<SecondaryAlertBodyField>? body,
  }) = _ShowSecondaryAlertPopUp;

  factory ShowSecondaryAlertPopUp.fromJson(Map<String, dynamic> json) =>
      _$ShowSecondaryAlertPopUpFromJson(json);
}

@freezed
class SecondaryAlertBodyField with _$SecondaryAlertBodyField {
  const factory SecondaryAlertBodyField({
    required String type,
    required String label,
    String? format,
    required String fieldName,
    @Default(false) bool mandatory,
  }) = _SecondaryAlertBodyField;

  factory SecondaryAlertBodyField.fromJson(Map<String, dynamic> json) =>
      _$SecondaryAlertBodyFieldFromJson(json);
}

@freezed
class AlertCondition with _$AlertCondition {
  const factory AlertCondition({
    required String expression, // e.g., condition or "DEFAULT"
    required String value, // e.g., "To Administer"
    String? title,
    String? description,
  }) = _AlertCondition;

  factory AlertCondition.fromJson(Map<String, dynamic> json) =>
      _$AlertConditionFromJson(json);
}

@freezed
class MultiEntityConfig with _$MultiEntityConfig {
  const factory MultiEntityConfig({
    required String sourcePageKey, // Page containing the multi-select field
    required String sourceFieldKey, // Field name of the multi-select
  }) = _MultiEntityConfig;

  factory MultiEntityConfig.fromJson(Map<String, dynamic> json) =>
      _$MultiEntityConfigFromJson(json);
}

@freezed
class ComparisonConfig with _$ComparisonConfig {
  @JsonSerializable(explicitToJson: true, includeIfNull: false)
  const factory ComparisonConfig({
    required String
        model, // table to search (e.g., "stock", "projectBeneficiary")
    required String extractKey, // field to match scanned value against
    @Default('additionalFields')
    String extractFrom, // "additionalFields" or "column"
    @Default([]) List<ComparisonFilter> filters,
    String? errorMessage, // Localization key for the error message
  }) = _ComparisonConfig;

  factory ComparisonConfig.fromJson(Map<String, dynamic> json) =>
      _$ComparisonConfigFromJson(json);
}

@freezed
class LabelPlaceHolder with _$LabelPlaceHolder {
  const factory LabelPlaceHolder({
    required String key,
    required String value,
  }) = _LabelPlaceHolder;

  factory LabelPlaceHolder.fromJson(Map<String, dynamic> json) =>
      _$LabelPlaceHolderFromJson(json);
}

@freezed
class ComparisonFilter with _$ComparisonFilter {
  @JsonSerializable(explicitToJson: true, includeIfNull: false)
  const factory ComparisonFilter({
    required String key, // DB column name (e.g., "senderId")
    required String
        value, // default template (e.g., "{{navigation.facilityFromWhich}}")
    @Default('equals') String operation,
    String?
        switchOn, // template for conditional switch (e.g., "{{navigation.stockEntryType}}")
    Map<String, String>?
        cases, // conditional overrides (e.g., {"ISSUED": "{{navigation.facilityToWhich}}"})
  }) = _ComparisonFilter;

  factory ComparisonFilter.fromJson(Map<String, dynamic> json) =>
      _$ComparisonFilterFromJson(json);
}

String? _stringOrNull(dynamic value) {
  return value is String ? value : null;
}

int? _intOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

NavigateToConfig? _navigateToConfigOrNull(dynamic value) {
  if (value is Map && value.isEmpty) {
    return null; // Treat {} as null
  }
  if (value is Map<String, dynamic>) {
    return NavigateToConfig.fromJson(value);
  }
  return null;
}

VisibilityCondition? _visibilityConditionOrNull(dynamic value) {
  if (value is Map && value.isEmpty) return null;

  if (value is Map<String, dynamic>) {
    final expr = value['expression'];

    // CASE 1 → expression: { ... }
    if (expr is Map<String, dynamic>) {
      return VisibilityCondition(
        expression: [VisibilityExpression.fromJson(expr)],
      );
    }

    // CASE 2 → expression: [ {...}, {...} ]
    if (expr is List) {
      return VisibilityCondition(
        expression: expr
            .whereType<Map<String, dynamic>>()
            .map((e) => VisibilityExpression.fromJson(e))
            .toList(),
      );
    }

    // FALLBACK
    return null;
  }

  return null;
}

List<ConditionalNavigateTo>? _conditionalNavigateListOrNull(dynamic value) {
  if (value is List) {
    if (value.isEmpty) return null;
    return value
        .whereType<Map<String, dynamic>>() // ignore nulls / wrong types
        .map((map) => ConditionalNavigateTo.fromJson(map))
        .toList();
  }
  return null;
}

// New: AutoFillCondition parser
List<AutoFillCondition>? _autoFillConditionListOrNull(dynamic value) {
  if (value is List) {
    if (value.isEmpty) return null;
    return value
        .whereType<Map<String, dynamic>>()
        .map((map) => AutoFillCondition.fromJson(map))
        .toList();
  }
  return null;
}

ShowAlertPopUp? _showAlertOrNull(dynamic value) {
  if (value is Map && value.isNotEmpty) {
    return ShowAlertPopUp.fromJson(Map<String, dynamic>.from(value));
  }
  return null;
}

ShowSecondaryAlertPopUp? _showSecondaryAlertOrNull(dynamic value) {
  if (value is Map && value.isNotEmpty) {
    return ShowSecondaryAlertPopUp.fromJson(Map<String, dynamic>.from(value));
  }
  return null;
}

/// Console values can arrive as numbers or text ("1", "1.0"); null when
/// missing, empty or negative.
int? _timerPartOrNull(dynamic value) {
  final number = value is num
      ? value
      : value is String
          ? num.tryParse(value.trim())
          : null;
  return number == null || number < 0 ? null : number.round();
}

/// true / false, also as text ("true", "False"); null otherwise.
bool? _boolOrNull(dynamic value) {
  if (value is bool) return value;
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'true':
        return true;
      case 'false':
        return false;
    }
  }
  return null;
}

PopupTimer? _popupTimerOrNull(dynamic value) {
  if (value is Map && value.isNotEmpty) {
    return PopupTimer.fromJson(Map<String, dynamic>.from(value));
  }
  return null;
}

MultiEntityConfig? _multiEntityConfigOrNull(dynamic value) {
  if (value is Map && value.isNotEmpty) {
    return MultiEntityConfig.fromJson(Map<String, dynamic>.from(value));
  }
  return null;
}

List<LabelPlaceHolder>? _labelPlaceHoldersOrNull(dynamic value) {
  if (value is List) {
    if (value.isEmpty) return null;
    return value
        .whereType<Map<String, dynamic>>()
        .map((map) => LabelPlaceHolder.fromJson(map))
        .toList();
  }
  return null;
}

ComparisonConfig? _comparisonConfigOrNull(dynamic value) {
  if (value is Map && value.isNotEmpty) {
    return ComparisonConfig.fromJson(Map<String, dynamic>.from(value));
  }
  return null;
}

enum FormulaBehavior { show, hide }

enum PropertySchemaFormat {
  date,
  latLng,
  custom,
  locality,
  select,
  numeric,
  dropdown,
  multiSelectDropdown,
  checkbox,
  radio,
  dob,
  scanner,
  idPopulator,
  mobileNumber,
  textArea,
  text;
}

enum PropertySchemaType { object, string, integer, boolean, dynamic }
