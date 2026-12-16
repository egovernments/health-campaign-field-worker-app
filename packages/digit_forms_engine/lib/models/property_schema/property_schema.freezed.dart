// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'property_schema.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

PropertySchema _$PropertySchemaFromJson(Map<String, dynamic> json) {
  return _PropertySchema.fromJson(json);
}

/// @nodoc
mixin _$PropertySchema {
  @JsonKey(name: 'type', unknownEnumValue: PropertySchemaType.string)
  PropertySchemaType get type => throw _privateConstructorUsedError;
  bool? get readOnly => throw _privateConstructorUsedError;
  bool? get displayOnly => throw _privateConstructorUsedError;
  bool? get hidden => throw _privateConstructorUsedError;
  Map<String, PropertySchema>? get properties =>
      throw _privateConstructorUsedError;
  List<Option>? get enums => throw _privateConstructorUsedError;
  String? get schemaCode => throw _privateConstructorUsedError;
  bool? get systemDate => throw _privateConstructorUsedError;
  bool? get charCount => throw _privateConstructorUsedError;
  @JsonKey(name: 'format', unknownEnumValue: PropertySchemaFormat.text)
  PropertySchemaFormat? get format => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _stringOrNull)
  String? get startDate => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _stringOrNull)
  String? get endDate => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _intOrNull)
  int? get minValue => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _intOrNull)
  int? get maxValue => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _intOrNull)
  int? get minLength => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _intOrNull)
  int? get maxLength => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _intOrNull)
  int? get min => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _intOrNull)
  int? get max => throw _privateConstructorUsedError;
  String? get helpText => throw _privateConstructorUsedError;
  String? get tooltip => throw _privateConstructorUsedError;
  String? get prefixText => throw _privateConstructorUsedError;
  String? get suffixText => throw _privateConstructorUsedError;
  String? get innerLabel => throw _privateConstructorUsedError;
  String? get label =>
      throw _privateConstructorUsedError; // Auto-capitalization for text inputs: "words" capitalizes the first
// letter of every word as the user types
  String? get textCapitalization => throw _privateConstructorUsedError;
  bool? get isMultiSelect => throw _privateConstructorUsedError;
  dynamic get value => throw _privateConstructorUsedError;
  DisplayBehavior? get displayBehavior => throw _privateConstructorUsedError;
  Map<String, dynamic>? get conditions => throw _privateConstructorUsedError;
  double? get order => throw _privateConstructorUsedError;
  String? get actionLabel => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  List<ValidationRule>? get validations => throw _privateConstructorUsedError;
  bool? get includeInForm => throw _privateConstructorUsedError;
  bool? get includeInSummary => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _navigateToConfigOrNull)
  NavigateToConfig? get navigateTo => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _visibilityConditionOrNull)
  VisibilityCondition? get visibilityCondition =>
      throw _privateConstructorUsedError;
  @JsonKey(fromJson: _conditionalNavigateListOrNull)
  List<ConditionalNavigateTo>? get conditionalNavigateTo =>
      throw _privateConstructorUsedError; // New: AutoFillCondition list
  @JsonKey(fromJson: _autoFillConditionListOrNull)
  List<AutoFillCondition>? get autoFillCondition =>
      throw _privateConstructorUsedError;
  @JsonKey(fromJson: _showAlertOrNull)
  ShowAlertPopUp? get showAlertPopUp =>
      throw _privateConstructorUsedError; // Secondary action alert popup (e.g., for reject confirmation with comment)
  @JsonKey(fromJson: _showSecondaryAlertOrNull)
  ShowSecondaryAlertPopUp? get showSecondaryAlertPopUp =>
      throw _privateConstructorUsedError; // Multi-entity tab configuration
  @JsonKey(fromJson: _multiEntityConfigOrNull)
  MultiEntityConfig? get multiEntityConfig =>
      throw _privateConstructorUsedError; // Screenshot protection for this page
  bool? get preventScreenCapture =>
      throw _privateConstructorUsedError; // Submit condition for pages - when true, form submits directly instead of navigating to next page
  @JsonKey(fromJson: _visibilityConditionOrNull)
  VisibilityCondition? get submitCondition =>
      throw _privateConstructorUsedError; // Secondary action button label (e.g., "Decline" button alongside "Accept")
  String? get secondaryActionLabel =>
      throw _privateConstructorUsedError; // Comparison config for scanner fields - enables duplicate detection against historical data
  @JsonKey(fromJson: _comparisonConfigOrNull)
  ComparisonConfig? get comparisonConfig =>
      throw _privateConstructorUsedError; // Named placeholder substitution for labels (e.g., {ID}, {NAME})
  @JsonKey(fromJson: _labelPlaceHoldersOrNull)
  List<LabelPlaceHolder>? get labelPlaceHolders =>
      throw _privateConstructorUsedError; // Named placeholder substitution for descriptions
  @JsonKey(fromJson: _labelPlaceHoldersOrNull)
  List<LabelPlaceHolder>? get descriptionPlaceHolders =>
      throw _privateConstructorUsedError; // Render page label/description outside the card (before it)
  bool? get showLabelOutsideCard =>
      throw _privateConstructorUsedError; // latLng fields: capture time after which Save is enabled whatever the accuracy
  @JsonKey(fromJson: _popupTimerOrNull)
  PopupTimer? get popupTimer =>
      throw _privateConstructorUsedError; // Tap tracking for this page's or field's buttons, e.g.
// { "track": true, "id": "save_location", "buttons": ["next"] }.
// Read by FormsEngineEvents; no block = not tracked.
  Map<String, dynamic>? get analytics => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $PropertySchemaCopyWith<PropertySchema> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PropertySchemaCopyWith<$Res> {
  factory $PropertySchemaCopyWith(
          PropertySchema value, $Res Function(PropertySchema) then) =
      _$PropertySchemaCopyWithImpl<$Res, PropertySchema>;
  @useResult
  $Res call(
      {@JsonKey(name: 'type', unknownEnumValue: PropertySchemaType.string)
      PropertySchemaType type,
      bool? readOnly,
      bool? displayOnly,
      bool? hidden,
      Map<String, PropertySchema>? properties,
      List<Option>? enums,
      String? schemaCode,
      bool? systemDate,
      bool? charCount,
      @JsonKey(name: 'format', unknownEnumValue: PropertySchemaFormat.text)
      PropertySchemaFormat? format,
      @JsonKey(fromJson: _stringOrNull) String? startDate,
      @JsonKey(fromJson: _stringOrNull) String? endDate,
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
      @JsonKey(fromJson: _autoFillConditionListOrNull)
      List<AutoFillCondition>? autoFillCondition,
      @JsonKey(fromJson: _showAlertOrNull) ShowAlertPopUp? showAlertPopUp,
      @JsonKey(fromJson: _showSecondaryAlertOrNull)
      ShowSecondaryAlertPopUp? showSecondaryAlertPopUp,
      @JsonKey(fromJson: _multiEntityConfigOrNull)
      MultiEntityConfig? multiEntityConfig,
      bool? preventScreenCapture,
      @JsonKey(fromJson: _visibilityConditionOrNull)
      VisibilityCondition? submitCondition,
      String? secondaryActionLabel,
      @JsonKey(fromJson: _comparisonConfigOrNull)
      ComparisonConfig? comparisonConfig,
      @JsonKey(fromJson: _labelPlaceHoldersOrNull)
      List<LabelPlaceHolder>? labelPlaceHolders,
      @JsonKey(fromJson: _labelPlaceHoldersOrNull)
      List<LabelPlaceHolder>? descriptionPlaceHolders,
      bool? showLabelOutsideCard,
      @JsonKey(fromJson: _popupTimerOrNull) PopupTimer? popupTimer,
      Map<String, dynamic>? analytics});

  $DisplayBehaviorCopyWith<$Res>? get displayBehavior;
  $NavigateToConfigCopyWith<$Res>? get navigateTo;
  $VisibilityConditionCopyWith<$Res>? get visibilityCondition;
  $ShowAlertPopUpCopyWith<$Res>? get showAlertPopUp;
  $ShowSecondaryAlertPopUpCopyWith<$Res>? get showSecondaryAlertPopUp;
  $MultiEntityConfigCopyWith<$Res>? get multiEntityConfig;
  $VisibilityConditionCopyWith<$Res>? get submitCondition;
  $ComparisonConfigCopyWith<$Res>? get comparisonConfig;
  $PopupTimerCopyWith<$Res>? get popupTimer;
}

/// @nodoc
class _$PropertySchemaCopyWithImpl<$Res, $Val extends PropertySchema>
    implements $PropertySchemaCopyWith<$Res> {
  _$PropertySchemaCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? type = null,
    Object? readOnly = freezed,
    Object? displayOnly = freezed,
    Object? hidden = freezed,
    Object? properties = freezed,
    Object? enums = freezed,
    Object? schemaCode = freezed,
    Object? systemDate = freezed,
    Object? charCount = freezed,
    Object? format = freezed,
    Object? startDate = freezed,
    Object? endDate = freezed,
    Object? minValue = freezed,
    Object? maxValue = freezed,
    Object? minLength = freezed,
    Object? maxLength = freezed,
    Object? min = freezed,
    Object? max = freezed,
    Object? helpText = freezed,
    Object? tooltip = freezed,
    Object? prefixText = freezed,
    Object? suffixText = freezed,
    Object? innerLabel = freezed,
    Object? label = freezed,
    Object? textCapitalization = freezed,
    Object? isMultiSelect = freezed,
    Object? value = freezed,
    Object? displayBehavior = freezed,
    Object? conditions = freezed,
    Object? order = freezed,
    Object? actionLabel = freezed,
    Object? description = freezed,
    Object? validations = freezed,
    Object? includeInForm = freezed,
    Object? includeInSummary = freezed,
    Object? navigateTo = freezed,
    Object? visibilityCondition = freezed,
    Object? conditionalNavigateTo = freezed,
    Object? autoFillCondition = freezed,
    Object? showAlertPopUp = freezed,
    Object? showSecondaryAlertPopUp = freezed,
    Object? multiEntityConfig = freezed,
    Object? preventScreenCapture = freezed,
    Object? submitCondition = freezed,
    Object? secondaryActionLabel = freezed,
    Object? comparisonConfig = freezed,
    Object? labelPlaceHolders = freezed,
    Object? descriptionPlaceHolders = freezed,
    Object? showLabelOutsideCard = freezed,
    Object? popupTimer = freezed,
    Object? analytics = freezed,
  }) {
    return _then(_value.copyWith(
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as PropertySchemaType,
      readOnly: freezed == readOnly
          ? _value.readOnly
          : readOnly // ignore: cast_nullable_to_non_nullable
              as bool?,
      displayOnly: freezed == displayOnly
          ? _value.displayOnly
          : displayOnly // ignore: cast_nullable_to_non_nullable
              as bool?,
      hidden: freezed == hidden
          ? _value.hidden
          : hidden // ignore: cast_nullable_to_non_nullable
              as bool?,
      properties: freezed == properties
          ? _value.properties
          : properties // ignore: cast_nullable_to_non_nullable
              as Map<String, PropertySchema>?,
      enums: freezed == enums
          ? _value.enums
          : enums // ignore: cast_nullable_to_non_nullable
              as List<Option>?,
      schemaCode: freezed == schemaCode
          ? _value.schemaCode
          : schemaCode // ignore: cast_nullable_to_non_nullable
              as String?,
      systemDate: freezed == systemDate
          ? _value.systemDate
          : systemDate // ignore: cast_nullable_to_non_nullable
              as bool?,
      charCount: freezed == charCount
          ? _value.charCount
          : charCount // ignore: cast_nullable_to_non_nullable
              as bool?,
      format: freezed == format
          ? _value.format
          : format // ignore: cast_nullable_to_non_nullable
              as PropertySchemaFormat?,
      startDate: freezed == startDate
          ? _value.startDate
          : startDate // ignore: cast_nullable_to_non_nullable
              as String?,
      endDate: freezed == endDate
          ? _value.endDate
          : endDate // ignore: cast_nullable_to_non_nullable
              as String?,
      minValue: freezed == minValue
          ? _value.minValue
          : minValue // ignore: cast_nullable_to_non_nullable
              as int?,
      maxValue: freezed == maxValue
          ? _value.maxValue
          : maxValue // ignore: cast_nullable_to_non_nullable
              as int?,
      minLength: freezed == minLength
          ? _value.minLength
          : minLength // ignore: cast_nullable_to_non_nullable
              as int?,
      maxLength: freezed == maxLength
          ? _value.maxLength
          : maxLength // ignore: cast_nullable_to_non_nullable
              as int?,
      min: freezed == min
          ? _value.min
          : min // ignore: cast_nullable_to_non_nullable
              as int?,
      max: freezed == max
          ? _value.max
          : max // ignore: cast_nullable_to_non_nullable
              as int?,
      helpText: freezed == helpText
          ? _value.helpText
          : helpText // ignore: cast_nullable_to_non_nullable
              as String?,
      tooltip: freezed == tooltip
          ? _value.tooltip
          : tooltip // ignore: cast_nullable_to_non_nullable
              as String?,
      prefixText: freezed == prefixText
          ? _value.prefixText
          : prefixText // ignore: cast_nullable_to_non_nullable
              as String?,
      suffixText: freezed == suffixText
          ? _value.suffixText
          : suffixText // ignore: cast_nullable_to_non_nullable
              as String?,
      innerLabel: freezed == innerLabel
          ? _value.innerLabel
          : innerLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      label: freezed == label
          ? _value.label
          : label // ignore: cast_nullable_to_non_nullable
              as String?,
      textCapitalization: freezed == textCapitalization
          ? _value.textCapitalization
          : textCapitalization // ignore: cast_nullable_to_non_nullable
              as String?,
      isMultiSelect: freezed == isMultiSelect
          ? _value.isMultiSelect
          : isMultiSelect // ignore: cast_nullable_to_non_nullable
              as bool?,
      value: freezed == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as dynamic,
      displayBehavior: freezed == displayBehavior
          ? _value.displayBehavior
          : displayBehavior // ignore: cast_nullable_to_non_nullable
              as DisplayBehavior?,
      conditions: freezed == conditions
          ? _value.conditions
          : conditions // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
      order: freezed == order
          ? _value.order
          : order // ignore: cast_nullable_to_non_nullable
              as double?,
      actionLabel: freezed == actionLabel
          ? _value.actionLabel
          : actionLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      validations: freezed == validations
          ? _value.validations
          : validations // ignore: cast_nullable_to_non_nullable
              as List<ValidationRule>?,
      includeInForm: freezed == includeInForm
          ? _value.includeInForm
          : includeInForm // ignore: cast_nullable_to_non_nullable
              as bool?,
      includeInSummary: freezed == includeInSummary
          ? _value.includeInSummary
          : includeInSummary // ignore: cast_nullable_to_non_nullable
              as bool?,
      navigateTo: freezed == navigateTo
          ? _value.navigateTo
          : navigateTo // ignore: cast_nullable_to_non_nullable
              as NavigateToConfig?,
      visibilityCondition: freezed == visibilityCondition
          ? _value.visibilityCondition
          : visibilityCondition // ignore: cast_nullable_to_non_nullable
              as VisibilityCondition?,
      conditionalNavigateTo: freezed == conditionalNavigateTo
          ? _value.conditionalNavigateTo
          : conditionalNavigateTo // ignore: cast_nullable_to_non_nullable
              as List<ConditionalNavigateTo>?,
      autoFillCondition: freezed == autoFillCondition
          ? _value.autoFillCondition
          : autoFillCondition // ignore: cast_nullable_to_non_nullable
              as List<AutoFillCondition>?,
      showAlertPopUp: freezed == showAlertPopUp
          ? _value.showAlertPopUp
          : showAlertPopUp // ignore: cast_nullable_to_non_nullable
              as ShowAlertPopUp?,
      showSecondaryAlertPopUp: freezed == showSecondaryAlertPopUp
          ? _value.showSecondaryAlertPopUp
          : showSecondaryAlertPopUp // ignore: cast_nullable_to_non_nullable
              as ShowSecondaryAlertPopUp?,
      multiEntityConfig: freezed == multiEntityConfig
          ? _value.multiEntityConfig
          : multiEntityConfig // ignore: cast_nullable_to_non_nullable
              as MultiEntityConfig?,
      preventScreenCapture: freezed == preventScreenCapture
          ? _value.preventScreenCapture
          : preventScreenCapture // ignore: cast_nullable_to_non_nullable
              as bool?,
      submitCondition: freezed == submitCondition
          ? _value.submitCondition
          : submitCondition // ignore: cast_nullable_to_non_nullable
              as VisibilityCondition?,
      secondaryActionLabel: freezed == secondaryActionLabel
          ? _value.secondaryActionLabel
          : secondaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      comparisonConfig: freezed == comparisonConfig
          ? _value.comparisonConfig
          : comparisonConfig // ignore: cast_nullable_to_non_nullable
              as ComparisonConfig?,
      labelPlaceHolders: freezed == labelPlaceHolders
          ? _value.labelPlaceHolders
          : labelPlaceHolders // ignore: cast_nullable_to_non_nullable
              as List<LabelPlaceHolder>?,
      descriptionPlaceHolders: freezed == descriptionPlaceHolders
          ? _value.descriptionPlaceHolders
          : descriptionPlaceHolders // ignore: cast_nullable_to_non_nullable
              as List<LabelPlaceHolder>?,
      showLabelOutsideCard: freezed == showLabelOutsideCard
          ? _value.showLabelOutsideCard
          : showLabelOutsideCard // ignore: cast_nullable_to_non_nullable
              as bool?,
      popupTimer: freezed == popupTimer
          ? _value.popupTimer
          : popupTimer // ignore: cast_nullable_to_non_nullable
              as PopupTimer?,
      analytics: freezed == analytics
          ? _value.analytics
          : analytics // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
    ) as $Val);
  }

  @override
  @pragma('vm:prefer-inline')
  $DisplayBehaviorCopyWith<$Res>? get displayBehavior {
    if (_value.displayBehavior == null) {
      return null;
    }

    return $DisplayBehaviorCopyWith<$Res>(_value.displayBehavior!, (value) {
      return _then(_value.copyWith(displayBehavior: value) as $Val);
    });
  }

  @override
  @pragma('vm:prefer-inline')
  $NavigateToConfigCopyWith<$Res>? get navigateTo {
    if (_value.navigateTo == null) {
      return null;
    }

    return $NavigateToConfigCopyWith<$Res>(_value.navigateTo!, (value) {
      return _then(_value.copyWith(navigateTo: value) as $Val);
    });
  }

  @override
  @pragma('vm:prefer-inline')
  $VisibilityConditionCopyWith<$Res>? get visibilityCondition {
    if (_value.visibilityCondition == null) {
      return null;
    }

    return $VisibilityConditionCopyWith<$Res>(_value.visibilityCondition!,
        (value) {
      return _then(_value.copyWith(visibilityCondition: value) as $Val);
    });
  }

  @override
  @pragma('vm:prefer-inline')
  $ShowAlertPopUpCopyWith<$Res>? get showAlertPopUp {
    if (_value.showAlertPopUp == null) {
      return null;
    }

    return $ShowAlertPopUpCopyWith<$Res>(_value.showAlertPopUp!, (value) {
      return _then(_value.copyWith(showAlertPopUp: value) as $Val);
    });
  }

  @override
  @pragma('vm:prefer-inline')
  $ShowSecondaryAlertPopUpCopyWith<$Res>? get showSecondaryAlertPopUp {
    if (_value.showSecondaryAlertPopUp == null) {
      return null;
    }

    return $ShowSecondaryAlertPopUpCopyWith<$Res>(
        _value.showSecondaryAlertPopUp!, (value) {
      return _then(_value.copyWith(showSecondaryAlertPopUp: value) as $Val);
    });
  }

  @override
  @pragma('vm:prefer-inline')
  $MultiEntityConfigCopyWith<$Res>? get multiEntityConfig {
    if (_value.multiEntityConfig == null) {
      return null;
    }

    return $MultiEntityConfigCopyWith<$Res>(_value.multiEntityConfig!, (value) {
      return _then(_value.copyWith(multiEntityConfig: value) as $Val);
    });
  }

  @override
  @pragma('vm:prefer-inline')
  $VisibilityConditionCopyWith<$Res>? get submitCondition {
    if (_value.submitCondition == null) {
      return null;
    }

    return $VisibilityConditionCopyWith<$Res>(_value.submitCondition!, (value) {
      return _then(_value.copyWith(submitCondition: value) as $Val);
    });
  }

  @override
  @pragma('vm:prefer-inline')
  $ComparisonConfigCopyWith<$Res>? get comparisonConfig {
    if (_value.comparisonConfig == null) {
      return null;
    }

    return $ComparisonConfigCopyWith<$Res>(_value.comparisonConfig!, (value) {
      return _then(_value.copyWith(comparisonConfig: value) as $Val);
    });
  }

  @override
  @pragma('vm:prefer-inline')
  $PopupTimerCopyWith<$Res>? get popupTimer {
    if (_value.popupTimer == null) {
      return null;
    }

    return $PopupTimerCopyWith<$Res>(_value.popupTimer!, (value) {
      return _then(_value.copyWith(popupTimer: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$PropertySchemaImplCopyWith<$Res>
    implements $PropertySchemaCopyWith<$Res> {
  factory _$$PropertySchemaImplCopyWith(_$PropertySchemaImpl value,
          $Res Function(_$PropertySchemaImpl) then) =
      __$$PropertySchemaImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'type', unknownEnumValue: PropertySchemaType.string)
      PropertySchemaType type,
      bool? readOnly,
      bool? displayOnly,
      bool? hidden,
      Map<String, PropertySchema>? properties,
      List<Option>? enums,
      String? schemaCode,
      bool? systemDate,
      bool? charCount,
      @JsonKey(name: 'format', unknownEnumValue: PropertySchemaFormat.text)
      PropertySchemaFormat? format,
      @JsonKey(fromJson: _stringOrNull) String? startDate,
      @JsonKey(fromJson: _stringOrNull) String? endDate,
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
      @JsonKey(fromJson: _autoFillConditionListOrNull)
      List<AutoFillCondition>? autoFillCondition,
      @JsonKey(fromJson: _showAlertOrNull) ShowAlertPopUp? showAlertPopUp,
      @JsonKey(fromJson: _showSecondaryAlertOrNull)
      ShowSecondaryAlertPopUp? showSecondaryAlertPopUp,
      @JsonKey(fromJson: _multiEntityConfigOrNull)
      MultiEntityConfig? multiEntityConfig,
      bool? preventScreenCapture,
      @JsonKey(fromJson: _visibilityConditionOrNull)
      VisibilityCondition? submitCondition,
      String? secondaryActionLabel,
      @JsonKey(fromJson: _comparisonConfigOrNull)
      ComparisonConfig? comparisonConfig,
      @JsonKey(fromJson: _labelPlaceHoldersOrNull)
      List<LabelPlaceHolder>? labelPlaceHolders,
      @JsonKey(fromJson: _labelPlaceHoldersOrNull)
      List<LabelPlaceHolder>? descriptionPlaceHolders,
      bool? showLabelOutsideCard,
      @JsonKey(fromJson: _popupTimerOrNull) PopupTimer? popupTimer,
      Map<String, dynamic>? analytics});

  @override
  $DisplayBehaviorCopyWith<$Res>? get displayBehavior;
  @override
  $NavigateToConfigCopyWith<$Res>? get navigateTo;
  @override
  $VisibilityConditionCopyWith<$Res>? get visibilityCondition;
  @override
  $ShowAlertPopUpCopyWith<$Res>? get showAlertPopUp;
  @override
  $ShowSecondaryAlertPopUpCopyWith<$Res>? get showSecondaryAlertPopUp;
  @override
  $MultiEntityConfigCopyWith<$Res>? get multiEntityConfig;
  @override
  $VisibilityConditionCopyWith<$Res>? get submitCondition;
  @override
  $ComparisonConfigCopyWith<$Res>? get comparisonConfig;
  @override
  $PopupTimerCopyWith<$Res>? get popupTimer;
}

/// @nodoc
class __$$PropertySchemaImplCopyWithImpl<$Res>
    extends _$PropertySchemaCopyWithImpl<$Res, _$PropertySchemaImpl>
    implements _$$PropertySchemaImplCopyWith<$Res> {
  __$$PropertySchemaImplCopyWithImpl(
      _$PropertySchemaImpl _value, $Res Function(_$PropertySchemaImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? type = null,
    Object? readOnly = freezed,
    Object? displayOnly = freezed,
    Object? hidden = freezed,
    Object? properties = freezed,
    Object? enums = freezed,
    Object? schemaCode = freezed,
    Object? systemDate = freezed,
    Object? charCount = freezed,
    Object? format = freezed,
    Object? startDate = freezed,
    Object? endDate = freezed,
    Object? minValue = freezed,
    Object? maxValue = freezed,
    Object? minLength = freezed,
    Object? maxLength = freezed,
    Object? min = freezed,
    Object? max = freezed,
    Object? helpText = freezed,
    Object? tooltip = freezed,
    Object? prefixText = freezed,
    Object? suffixText = freezed,
    Object? innerLabel = freezed,
    Object? label = freezed,
    Object? textCapitalization = freezed,
    Object? isMultiSelect = freezed,
    Object? value = freezed,
    Object? displayBehavior = freezed,
    Object? conditions = freezed,
    Object? order = freezed,
    Object? actionLabel = freezed,
    Object? description = freezed,
    Object? validations = freezed,
    Object? includeInForm = freezed,
    Object? includeInSummary = freezed,
    Object? navigateTo = freezed,
    Object? visibilityCondition = freezed,
    Object? conditionalNavigateTo = freezed,
    Object? autoFillCondition = freezed,
    Object? showAlertPopUp = freezed,
    Object? showSecondaryAlertPopUp = freezed,
    Object? multiEntityConfig = freezed,
    Object? preventScreenCapture = freezed,
    Object? submitCondition = freezed,
    Object? secondaryActionLabel = freezed,
    Object? comparisonConfig = freezed,
    Object? labelPlaceHolders = freezed,
    Object? descriptionPlaceHolders = freezed,
    Object? showLabelOutsideCard = freezed,
    Object? popupTimer = freezed,
    Object? analytics = freezed,
  }) {
    return _then(_$PropertySchemaImpl(
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as PropertySchemaType,
      readOnly: freezed == readOnly
          ? _value.readOnly
          : readOnly // ignore: cast_nullable_to_non_nullable
              as bool?,
      displayOnly: freezed == displayOnly
          ? _value.displayOnly
          : displayOnly // ignore: cast_nullable_to_non_nullable
              as bool?,
      hidden: freezed == hidden
          ? _value.hidden
          : hidden // ignore: cast_nullable_to_non_nullable
              as bool?,
      properties: freezed == properties
          ? _value._properties
          : properties // ignore: cast_nullable_to_non_nullable
              as Map<String, PropertySchema>?,
      enums: freezed == enums
          ? _value._enums
          : enums // ignore: cast_nullable_to_non_nullable
              as List<Option>?,
      schemaCode: freezed == schemaCode
          ? _value.schemaCode
          : schemaCode // ignore: cast_nullable_to_non_nullable
              as String?,
      systemDate: freezed == systemDate
          ? _value.systemDate
          : systemDate // ignore: cast_nullable_to_non_nullable
              as bool?,
      charCount: freezed == charCount
          ? _value.charCount
          : charCount // ignore: cast_nullable_to_non_nullable
              as bool?,
      format: freezed == format
          ? _value.format
          : format // ignore: cast_nullable_to_non_nullable
              as PropertySchemaFormat?,
      startDate: freezed == startDate
          ? _value.startDate
          : startDate // ignore: cast_nullable_to_non_nullable
              as String?,
      endDate: freezed == endDate
          ? _value.endDate
          : endDate // ignore: cast_nullable_to_non_nullable
              as String?,
      minValue: freezed == minValue
          ? _value.minValue
          : minValue // ignore: cast_nullable_to_non_nullable
              as int?,
      maxValue: freezed == maxValue
          ? _value.maxValue
          : maxValue // ignore: cast_nullable_to_non_nullable
              as int?,
      minLength: freezed == minLength
          ? _value.minLength
          : minLength // ignore: cast_nullable_to_non_nullable
              as int?,
      maxLength: freezed == maxLength
          ? _value.maxLength
          : maxLength // ignore: cast_nullable_to_non_nullable
              as int?,
      min: freezed == min
          ? _value.min
          : min // ignore: cast_nullable_to_non_nullable
              as int?,
      max: freezed == max
          ? _value.max
          : max // ignore: cast_nullable_to_non_nullable
              as int?,
      helpText: freezed == helpText
          ? _value.helpText
          : helpText // ignore: cast_nullable_to_non_nullable
              as String?,
      tooltip: freezed == tooltip
          ? _value.tooltip
          : tooltip // ignore: cast_nullable_to_non_nullable
              as String?,
      prefixText: freezed == prefixText
          ? _value.prefixText
          : prefixText // ignore: cast_nullable_to_non_nullable
              as String?,
      suffixText: freezed == suffixText
          ? _value.suffixText
          : suffixText // ignore: cast_nullable_to_non_nullable
              as String?,
      innerLabel: freezed == innerLabel
          ? _value.innerLabel
          : innerLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      label: freezed == label
          ? _value.label
          : label // ignore: cast_nullable_to_non_nullable
              as String?,
      textCapitalization: freezed == textCapitalization
          ? _value.textCapitalization
          : textCapitalization // ignore: cast_nullable_to_non_nullable
              as String?,
      isMultiSelect: freezed == isMultiSelect
          ? _value.isMultiSelect
          : isMultiSelect // ignore: cast_nullable_to_non_nullable
              as bool?,
      value: freezed == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as dynamic,
      displayBehavior: freezed == displayBehavior
          ? _value.displayBehavior
          : displayBehavior // ignore: cast_nullable_to_non_nullable
              as DisplayBehavior?,
      conditions: freezed == conditions
          ? _value._conditions
          : conditions // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
      order: freezed == order
          ? _value.order
          : order // ignore: cast_nullable_to_non_nullable
              as double?,
      actionLabel: freezed == actionLabel
          ? _value.actionLabel
          : actionLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      validations: freezed == validations
          ? _value._validations
          : validations // ignore: cast_nullable_to_non_nullable
              as List<ValidationRule>?,
      includeInForm: freezed == includeInForm
          ? _value.includeInForm
          : includeInForm // ignore: cast_nullable_to_non_nullable
              as bool?,
      includeInSummary: freezed == includeInSummary
          ? _value.includeInSummary
          : includeInSummary // ignore: cast_nullable_to_non_nullable
              as bool?,
      navigateTo: freezed == navigateTo
          ? _value.navigateTo
          : navigateTo // ignore: cast_nullable_to_non_nullable
              as NavigateToConfig?,
      visibilityCondition: freezed == visibilityCondition
          ? _value.visibilityCondition
          : visibilityCondition // ignore: cast_nullable_to_non_nullable
              as VisibilityCondition?,
      conditionalNavigateTo: freezed == conditionalNavigateTo
          ? _value._conditionalNavigateTo
          : conditionalNavigateTo // ignore: cast_nullable_to_non_nullable
              as List<ConditionalNavigateTo>?,
      autoFillCondition: freezed == autoFillCondition
          ? _value._autoFillCondition
          : autoFillCondition // ignore: cast_nullable_to_non_nullable
              as List<AutoFillCondition>?,
      showAlertPopUp: freezed == showAlertPopUp
          ? _value.showAlertPopUp
          : showAlertPopUp // ignore: cast_nullable_to_non_nullable
              as ShowAlertPopUp?,
      showSecondaryAlertPopUp: freezed == showSecondaryAlertPopUp
          ? _value.showSecondaryAlertPopUp
          : showSecondaryAlertPopUp // ignore: cast_nullable_to_non_nullable
              as ShowSecondaryAlertPopUp?,
      multiEntityConfig: freezed == multiEntityConfig
          ? _value.multiEntityConfig
          : multiEntityConfig // ignore: cast_nullable_to_non_nullable
              as MultiEntityConfig?,
      preventScreenCapture: freezed == preventScreenCapture
          ? _value.preventScreenCapture
          : preventScreenCapture // ignore: cast_nullable_to_non_nullable
              as bool?,
      submitCondition: freezed == submitCondition
          ? _value.submitCondition
          : submitCondition // ignore: cast_nullable_to_non_nullable
              as VisibilityCondition?,
      secondaryActionLabel: freezed == secondaryActionLabel
          ? _value.secondaryActionLabel
          : secondaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String?,
      comparisonConfig: freezed == comparisonConfig
          ? _value.comparisonConfig
          : comparisonConfig // ignore: cast_nullable_to_non_nullable
              as ComparisonConfig?,
      labelPlaceHolders: freezed == labelPlaceHolders
          ? _value._labelPlaceHolders
          : labelPlaceHolders // ignore: cast_nullable_to_non_nullable
              as List<LabelPlaceHolder>?,
      descriptionPlaceHolders: freezed == descriptionPlaceHolders
          ? _value._descriptionPlaceHolders
          : descriptionPlaceHolders // ignore: cast_nullable_to_non_nullable
              as List<LabelPlaceHolder>?,
      showLabelOutsideCard: freezed == showLabelOutsideCard
          ? _value.showLabelOutsideCard
          : showLabelOutsideCard // ignore: cast_nullable_to_non_nullable
              as bool?,
      popupTimer: freezed == popupTimer
          ? _value.popupTimer
          : popupTimer // ignore: cast_nullable_to_non_nullable
              as PopupTimer?,
      analytics: freezed == analytics
          ? _value._analytics
          : analytics // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
    ));
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true, includeIfNull: false)
class _$PropertySchemaImpl implements _PropertySchema {
  const _$PropertySchemaImpl(
      {@JsonKey(name: 'type', unknownEnumValue: PropertySchemaType.string)
      required this.type,
      this.readOnly,
      this.displayOnly,
      this.hidden,
      final Map<String, PropertySchema>? properties,
      final List<Option>? enums,
      this.schemaCode,
      this.systemDate,
      this.charCount,
      @JsonKey(name: 'format', unknownEnumValue: PropertySchemaFormat.text)
      this.format,
      @JsonKey(fromJson: _stringOrNull) this.startDate,
      @JsonKey(fromJson: _stringOrNull) this.endDate,
      @JsonKey(fromJson: _intOrNull) this.minValue,
      @JsonKey(fromJson: _intOrNull) this.maxValue,
      @JsonKey(fromJson: _intOrNull) this.minLength,
      @JsonKey(fromJson: _intOrNull) this.maxLength,
      @JsonKey(fromJson: _intOrNull) this.min,
      @JsonKey(fromJson: _intOrNull) this.max,
      this.helpText,
      this.tooltip,
      this.prefixText,
      this.suffixText,
      this.innerLabel,
      this.label,
      this.textCapitalization,
      this.isMultiSelect,
      this.value,
      this.displayBehavior,
      final Map<String, dynamic>? conditions,
      this.order,
      this.actionLabel,
      this.description,
      final List<ValidationRule>? validations,
      this.includeInForm,
      this.includeInSummary,
      @JsonKey(fromJson: _navigateToConfigOrNull) this.navigateTo,
      @JsonKey(fromJson: _visibilityConditionOrNull) this.visibilityCondition,
      @JsonKey(fromJson: _conditionalNavigateListOrNull)
      final List<ConditionalNavigateTo>? conditionalNavigateTo,
      @JsonKey(fromJson: _autoFillConditionListOrNull)
      final List<AutoFillCondition>? autoFillCondition,
      @JsonKey(fromJson: _showAlertOrNull) this.showAlertPopUp,
      @JsonKey(fromJson: _showSecondaryAlertOrNull)
      this.showSecondaryAlertPopUp,
      @JsonKey(fromJson: _multiEntityConfigOrNull) this.multiEntityConfig,
      this.preventScreenCapture,
      @JsonKey(fromJson: _visibilityConditionOrNull) this.submitCondition,
      this.secondaryActionLabel,
      @JsonKey(fromJson: _comparisonConfigOrNull) this.comparisonConfig,
      @JsonKey(fromJson: _labelPlaceHoldersOrNull)
      final List<LabelPlaceHolder>? labelPlaceHolders,
      @JsonKey(fromJson: _labelPlaceHoldersOrNull)
      final List<LabelPlaceHolder>? descriptionPlaceHolders,
      this.showLabelOutsideCard,
      @JsonKey(fromJson: _popupTimerOrNull) this.popupTimer,
      final Map<String, dynamic>? analytics})
      : _properties = properties,
        _enums = enums,
        _conditions = conditions,
        _validations = validations,
        _conditionalNavigateTo = conditionalNavigateTo,
        _autoFillCondition = autoFillCondition,
        _labelPlaceHolders = labelPlaceHolders,
        _descriptionPlaceHolders = descriptionPlaceHolders,
        _analytics = analytics;

  factory _$PropertySchemaImpl.fromJson(Map<String, dynamic> json) =>
      _$$PropertySchemaImplFromJson(json);

  @override
  @JsonKey(name: 'type', unknownEnumValue: PropertySchemaType.string)
  final PropertySchemaType type;
  @override
  final bool? readOnly;
  @override
  final bool? displayOnly;
  @override
  final bool? hidden;
  final Map<String, PropertySchema>? _properties;
  @override
  Map<String, PropertySchema>? get properties {
    final value = _properties;
    if (value == null) return null;
    if (_properties is EqualUnmodifiableMapView) return _properties;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  final List<Option>? _enums;
  @override
  List<Option>? get enums {
    final value = _enums;
    if (value == null) return null;
    if (_enums is EqualUnmodifiableListView) return _enums;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final String? schemaCode;
  @override
  final bool? systemDate;
  @override
  final bool? charCount;
  @override
  @JsonKey(name: 'format', unknownEnumValue: PropertySchemaFormat.text)
  final PropertySchemaFormat? format;
  @override
  @JsonKey(fromJson: _stringOrNull)
  final String? startDate;
  @override
  @JsonKey(fromJson: _stringOrNull)
  final String? endDate;
  @override
  @JsonKey(fromJson: _intOrNull)
  final int? minValue;
  @override
  @JsonKey(fromJson: _intOrNull)
  final int? maxValue;
  @override
  @JsonKey(fromJson: _intOrNull)
  final int? minLength;
  @override
  @JsonKey(fromJson: _intOrNull)
  final int? maxLength;
  @override
  @JsonKey(fromJson: _intOrNull)
  final int? min;
  @override
  @JsonKey(fromJson: _intOrNull)
  final int? max;
  @override
  final String? helpText;
  @override
  final String? tooltip;
  @override
  final String? prefixText;
  @override
  final String? suffixText;
  @override
  final String? innerLabel;
  @override
  final String? label;
// Auto-capitalization for text inputs: "words" capitalizes the first
// letter of every word as the user types
  @override
  final String? textCapitalization;
  @override
  final bool? isMultiSelect;
  @override
  final dynamic value;
  @override
  final DisplayBehavior? displayBehavior;
  final Map<String, dynamic>? _conditions;
  @override
  Map<String, dynamic>? get conditions {
    final value = _conditions;
    if (value == null) return null;
    if (_conditions is EqualUnmodifiableMapView) return _conditions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  final double? order;
  @override
  final String? actionLabel;
  @override
  final String? description;
  final List<ValidationRule>? _validations;
  @override
  List<ValidationRule>? get validations {
    final value = _validations;
    if (value == null) return null;
    if (_validations is EqualUnmodifiableListView) return _validations;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final bool? includeInForm;
  @override
  final bool? includeInSummary;
  @override
  @JsonKey(fromJson: _navigateToConfigOrNull)
  final NavigateToConfig? navigateTo;
  @override
  @JsonKey(fromJson: _visibilityConditionOrNull)
  final VisibilityCondition? visibilityCondition;
  final List<ConditionalNavigateTo>? _conditionalNavigateTo;
  @override
  @JsonKey(fromJson: _conditionalNavigateListOrNull)
  List<ConditionalNavigateTo>? get conditionalNavigateTo {
    final value = _conditionalNavigateTo;
    if (value == null) return null;
    if (_conditionalNavigateTo is EqualUnmodifiableListView)
      return _conditionalNavigateTo;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

// New: AutoFillCondition list
  final List<AutoFillCondition>? _autoFillCondition;
// New: AutoFillCondition list
  @override
  @JsonKey(fromJson: _autoFillConditionListOrNull)
  List<AutoFillCondition>? get autoFillCondition {
    final value = _autoFillCondition;
    if (value == null) return null;
    if (_autoFillCondition is EqualUnmodifiableListView)
      return _autoFillCondition;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  @JsonKey(fromJson: _showAlertOrNull)
  final ShowAlertPopUp? showAlertPopUp;
// Secondary action alert popup (e.g., for reject confirmation with comment)
  @override
  @JsonKey(fromJson: _showSecondaryAlertOrNull)
  final ShowSecondaryAlertPopUp? showSecondaryAlertPopUp;
// Multi-entity tab configuration
  @override
  @JsonKey(fromJson: _multiEntityConfigOrNull)
  final MultiEntityConfig? multiEntityConfig;
// Screenshot protection for this page
  @override
  final bool? preventScreenCapture;
// Submit condition for pages - when true, form submits directly instead of navigating to next page
  @override
  @JsonKey(fromJson: _visibilityConditionOrNull)
  final VisibilityCondition? submitCondition;
// Secondary action button label (e.g., "Decline" button alongside "Accept")
  @override
  final String? secondaryActionLabel;
// Comparison config for scanner fields - enables duplicate detection against historical data
  @override
  @JsonKey(fromJson: _comparisonConfigOrNull)
  final ComparisonConfig? comparisonConfig;
// Named placeholder substitution for labels (e.g., {ID}, {NAME})
  final List<LabelPlaceHolder>? _labelPlaceHolders;
// Named placeholder substitution for labels (e.g., {ID}, {NAME})
  @override
  @JsonKey(fromJson: _labelPlaceHoldersOrNull)
  List<LabelPlaceHolder>? get labelPlaceHolders {
    final value = _labelPlaceHolders;
    if (value == null) return null;
    if (_labelPlaceHolders is EqualUnmodifiableListView)
      return _labelPlaceHolders;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

// Named placeholder substitution for descriptions
  final List<LabelPlaceHolder>? _descriptionPlaceHolders;
// Named placeholder substitution for descriptions
  @override
  @JsonKey(fromJson: _labelPlaceHoldersOrNull)
  List<LabelPlaceHolder>? get descriptionPlaceHolders {
    final value = _descriptionPlaceHolders;
    if (value == null) return null;
    if (_descriptionPlaceHolders is EqualUnmodifiableListView)
      return _descriptionPlaceHolders;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

// Render page label/description outside the card (before it)
  @override
  final bool? showLabelOutsideCard;
// latLng fields: capture time after which Save is enabled whatever the accuracy
  @override
  @JsonKey(fromJson: _popupTimerOrNull)
  final PopupTimer? popupTimer;
// Tap tracking for this page's or field's buttons, e.g.
// { "track": true, "id": "save_location", "buttons": ["next"] }.
// Read by FormsEngineEvents; no block = not tracked.
  final Map<String, dynamic>? _analytics;
// Tap tracking for this page's or field's buttons, e.g.
// { "track": true, "id": "save_location", "buttons": ["next"] }.
// Read by FormsEngineEvents; no block = not tracked.
  @override
  Map<String, dynamic>? get analytics {
    final value = _analytics;
    if (value == null) return null;
    if (_analytics is EqualUnmodifiableMapView) return _analytics;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  String toString() {
    return 'PropertySchema(type: $type, readOnly: $readOnly, displayOnly: $displayOnly, hidden: $hidden, properties: $properties, enums: $enums, schemaCode: $schemaCode, systemDate: $systemDate, charCount: $charCount, format: $format, startDate: $startDate, endDate: $endDate, minValue: $minValue, maxValue: $maxValue, minLength: $minLength, maxLength: $maxLength, min: $min, max: $max, helpText: $helpText, tooltip: $tooltip, prefixText: $prefixText, suffixText: $suffixText, innerLabel: $innerLabel, label: $label, textCapitalization: $textCapitalization, isMultiSelect: $isMultiSelect, value: $value, displayBehavior: $displayBehavior, conditions: $conditions, order: $order, actionLabel: $actionLabel, description: $description, validations: $validations, includeInForm: $includeInForm, includeInSummary: $includeInSummary, navigateTo: $navigateTo, visibilityCondition: $visibilityCondition, conditionalNavigateTo: $conditionalNavigateTo, autoFillCondition: $autoFillCondition, showAlertPopUp: $showAlertPopUp, showSecondaryAlertPopUp: $showSecondaryAlertPopUp, multiEntityConfig: $multiEntityConfig, preventScreenCapture: $preventScreenCapture, submitCondition: $submitCondition, secondaryActionLabel: $secondaryActionLabel, comparisonConfig: $comparisonConfig, labelPlaceHolders: $labelPlaceHolders, descriptionPlaceHolders: $descriptionPlaceHolders, showLabelOutsideCard: $showLabelOutsideCard, popupTimer: $popupTimer, analytics: $analytics)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$PropertySchemaImpl &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.readOnly, readOnly) ||
                other.readOnly == readOnly) &&
            (identical(other.displayOnly, displayOnly) ||
                other.displayOnly == displayOnly) &&
            (identical(other.hidden, hidden) || other.hidden == hidden) &&
            const DeepCollectionEquality()
                .equals(other._properties, _properties) &&
            const DeepCollectionEquality().equals(other._enums, _enums) &&
            (identical(other.schemaCode, schemaCode) ||
                other.schemaCode == schemaCode) &&
            (identical(other.systemDate, systemDate) ||
                other.systemDate == systemDate) &&
            (identical(other.charCount, charCount) ||
                other.charCount == charCount) &&
            (identical(other.format, format) || other.format == format) &&
            (identical(other.startDate, startDate) ||
                other.startDate == startDate) &&
            (identical(other.endDate, endDate) || other.endDate == endDate) &&
            (identical(other.minValue, minValue) ||
                other.minValue == minValue) &&
            (identical(other.maxValue, maxValue) ||
                other.maxValue == maxValue) &&
            (identical(other.minLength, minLength) ||
                other.minLength == minLength) &&
            (identical(other.maxLength, maxLength) ||
                other.maxLength == maxLength) &&
            (identical(other.min, min) || other.min == min) &&
            (identical(other.max, max) || other.max == max) &&
            (identical(other.helpText, helpText) ||
                other.helpText == helpText) &&
            (identical(other.tooltip, tooltip) || other.tooltip == tooltip) &&
            (identical(other.prefixText, prefixText) ||
                other.prefixText == prefixText) &&
            (identical(other.suffixText, suffixText) ||
                other.suffixText == suffixText) &&
            (identical(other.innerLabel, innerLabel) ||
                other.innerLabel == innerLabel) &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.textCapitalization, textCapitalization) ||
                other.textCapitalization == textCapitalization) &&
            (identical(other.isMultiSelect, isMultiSelect) ||
                other.isMultiSelect == isMultiSelect) &&
            const DeepCollectionEquality().equals(other.value, value) &&
            (identical(other.displayBehavior, displayBehavior) ||
                other.displayBehavior == displayBehavior) &&
            const DeepCollectionEquality()
                .equals(other._conditions, _conditions) &&
            (identical(other.order, order) || other.order == order) &&
            (identical(other.actionLabel, actionLabel) ||
                other.actionLabel == actionLabel) &&
            (identical(other.description, description) ||
                other.description == description) &&
            const DeepCollectionEquality()
                .equals(other._validations, _validations) &&
            (identical(other.includeInForm, includeInForm) ||
                other.includeInForm == includeInForm) &&
            (identical(other.includeInSummary, includeInSummary) ||
                other.includeInSummary == includeInSummary) &&
            (identical(other.navigateTo, navigateTo) ||
                other.navigateTo == navigateTo) &&
            (identical(other.visibilityCondition, visibilityCondition) ||
                other.visibilityCondition == visibilityCondition) &&
            const DeepCollectionEquality()
                .equals(other._conditionalNavigateTo, _conditionalNavigateTo) &&
            const DeepCollectionEquality()
                .equals(other._autoFillCondition, _autoFillCondition) &&
            (identical(other.showAlertPopUp, showAlertPopUp) ||
                other.showAlertPopUp == showAlertPopUp) &&
            (identical(other.showSecondaryAlertPopUp, showSecondaryAlertPopUp) ||
                other.showSecondaryAlertPopUp == showSecondaryAlertPopUp) &&
            (identical(other.multiEntityConfig, multiEntityConfig) ||
                other.multiEntityConfig == multiEntityConfig) &&
            (identical(other.preventScreenCapture, preventScreenCapture) ||
                other.preventScreenCapture == preventScreenCapture) &&
            (identical(other.submitCondition, submitCondition) ||
                other.submitCondition == submitCondition) &&
            (identical(other.secondaryActionLabel, secondaryActionLabel) ||
                other.secondaryActionLabel == secondaryActionLabel) &&
            (identical(other.comparisonConfig, comparisonConfig) ||
                other.comparisonConfig == comparisonConfig) &&
            const DeepCollectionEquality()
                .equals(other._labelPlaceHolders, _labelPlaceHolders) &&
            const DeepCollectionEquality().equals(
                other._descriptionPlaceHolders, _descriptionPlaceHolders) &&
            (identical(other.showLabelOutsideCard, showLabelOutsideCard) ||
                other.showLabelOutsideCard == showLabelOutsideCard) &&
            (identical(other.popupTimer, popupTimer) ||
                other.popupTimer == popupTimer) &&
            const DeepCollectionEquality()
                .equals(other._analytics, _analytics));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        type,
        readOnly,
        displayOnly,
        hidden,
        const DeepCollectionEquality().hash(_properties),
        const DeepCollectionEquality().hash(_enums),
        schemaCode,
        systemDate,
        charCount,
        format,
        startDate,
        endDate,
        minValue,
        maxValue,
        minLength,
        maxLength,
        min,
        max,
        helpText,
        tooltip,
        prefixText,
        suffixText,
        innerLabel,
        label,
        textCapitalization,
        isMultiSelect,
        const DeepCollectionEquality().hash(value),
        displayBehavior,
        const DeepCollectionEquality().hash(_conditions),
        order,
        actionLabel,
        description,
        const DeepCollectionEquality().hash(_validations),
        includeInForm,
        includeInSummary,
        navigateTo,
        visibilityCondition,
        const DeepCollectionEquality().hash(_conditionalNavigateTo),
        const DeepCollectionEquality().hash(_autoFillCondition),
        showAlertPopUp,
        showSecondaryAlertPopUp,
        multiEntityConfig,
        preventScreenCapture,
        submitCondition,
        secondaryActionLabel,
        comparisonConfig,
        const DeepCollectionEquality().hash(_labelPlaceHolders),
        const DeepCollectionEquality().hash(_descriptionPlaceHolders),
        showLabelOutsideCard,
        popupTimer,
        const DeepCollectionEquality().hash(_analytics)
      ]);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$PropertySchemaImplCopyWith<_$PropertySchemaImpl> get copyWith =>
      __$$PropertySchemaImplCopyWithImpl<_$PropertySchemaImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$PropertySchemaImplToJson(
      this,
    );
  }
}

abstract class _PropertySchema implements PropertySchema {
  const factory _PropertySchema(
      {@JsonKey(name: 'type', unknownEnumValue: PropertySchemaType.string)
      required final PropertySchemaType type,
      final bool? readOnly,
      final bool? displayOnly,
      final bool? hidden,
      final Map<String, PropertySchema>? properties,
      final List<Option>? enums,
      final String? schemaCode,
      final bool? systemDate,
      final bool? charCount,
      @JsonKey(name: 'format', unknownEnumValue: PropertySchemaFormat.text)
      final PropertySchemaFormat? format,
      @JsonKey(fromJson: _stringOrNull) final String? startDate,
      @JsonKey(fromJson: _stringOrNull) final String? endDate,
      @JsonKey(fromJson: _intOrNull) final int? minValue,
      @JsonKey(fromJson: _intOrNull) final int? maxValue,
      @JsonKey(fromJson: _intOrNull) final int? minLength,
      @JsonKey(fromJson: _intOrNull) final int? maxLength,
      @JsonKey(fromJson: _intOrNull) final int? min,
      @JsonKey(fromJson: _intOrNull) final int? max,
      final String? helpText,
      final String? tooltip,
      final String? prefixText,
      final String? suffixText,
      final String? innerLabel,
      final String? label,
      final String? textCapitalization,
      final bool? isMultiSelect,
      final dynamic value,
      final DisplayBehavior? displayBehavior,
      final Map<String, dynamic>? conditions,
      final double? order,
      final String? actionLabel,
      final String? description,
      final List<ValidationRule>? validations,
      final bool? includeInForm,
      final bool? includeInSummary,
      @JsonKey(fromJson: _navigateToConfigOrNull)
      final NavigateToConfig? navigateTo,
      @JsonKey(fromJson: _visibilityConditionOrNull)
      final VisibilityCondition? visibilityCondition,
      @JsonKey(fromJson: _conditionalNavigateListOrNull)
      final List<ConditionalNavigateTo>? conditionalNavigateTo,
      @JsonKey(fromJson: _autoFillConditionListOrNull)
      final List<AutoFillCondition>? autoFillCondition,
      @JsonKey(fromJson: _showAlertOrNull) final ShowAlertPopUp? showAlertPopUp,
      @JsonKey(fromJson: _showSecondaryAlertOrNull)
      final ShowSecondaryAlertPopUp? showSecondaryAlertPopUp,
      @JsonKey(fromJson: _multiEntityConfigOrNull)
      final MultiEntityConfig? multiEntityConfig,
      final bool? preventScreenCapture,
      @JsonKey(fromJson: _visibilityConditionOrNull)
      final VisibilityCondition? submitCondition,
      final String? secondaryActionLabel,
      @JsonKey(fromJson: _comparisonConfigOrNull)
      final ComparisonConfig? comparisonConfig,
      @JsonKey(fromJson: _labelPlaceHoldersOrNull)
      final List<LabelPlaceHolder>? labelPlaceHolders,
      @JsonKey(fromJson: _labelPlaceHoldersOrNull)
      final List<LabelPlaceHolder>? descriptionPlaceHolders,
      final bool? showLabelOutsideCard,
      @JsonKey(fromJson: _popupTimerOrNull) final PopupTimer? popupTimer,
      final Map<String, dynamic>? analytics}) = _$PropertySchemaImpl;

  factory _PropertySchema.fromJson(Map<String, dynamic> json) =
      _$PropertySchemaImpl.fromJson;

  @override
  @JsonKey(name: 'type', unknownEnumValue: PropertySchemaType.string)
  PropertySchemaType get type;
  @override
  bool? get readOnly;
  @override
  bool? get displayOnly;
  @override
  bool? get hidden;
  @override
  Map<String, PropertySchema>? get properties;
  @override
  List<Option>? get enums;
  @override
  String? get schemaCode;
  @override
  bool? get systemDate;
  @override
  bool? get charCount;
  @override
  @JsonKey(name: 'format', unknownEnumValue: PropertySchemaFormat.text)
  PropertySchemaFormat? get format;
  @override
  @JsonKey(fromJson: _stringOrNull)
  String? get startDate;
  @override
  @JsonKey(fromJson: _stringOrNull)
  String? get endDate;
  @override
  @JsonKey(fromJson: _intOrNull)
  int? get minValue;
  @override
  @JsonKey(fromJson: _intOrNull)
  int? get maxValue;
  @override
  @JsonKey(fromJson: _intOrNull)
  int? get minLength;
  @override
  @JsonKey(fromJson: _intOrNull)
  int? get maxLength;
  @override
  @JsonKey(fromJson: _intOrNull)
  int? get min;
  @override
  @JsonKey(fromJson: _intOrNull)
  int? get max;
  @override
  String? get helpText;
  @override
  String? get tooltip;
  @override
  String? get prefixText;
  @override
  String? get suffixText;
  @override
  String? get innerLabel;
  @override
  String? get label;
  @override // Auto-capitalization for text inputs: "words" capitalizes the first
// letter of every word as the user types
  String? get textCapitalization;
  @override
  bool? get isMultiSelect;
  @override
  dynamic get value;
  @override
  DisplayBehavior? get displayBehavior;
  @override
  Map<String, dynamic>? get conditions;
  @override
  double? get order;
  @override
  String? get actionLabel;
  @override
  String? get description;
  @override
  List<ValidationRule>? get validations;
  @override
  bool? get includeInForm;
  @override
  bool? get includeInSummary;
  @override
  @JsonKey(fromJson: _navigateToConfigOrNull)
  NavigateToConfig? get navigateTo;
  @override
  @JsonKey(fromJson: _visibilityConditionOrNull)
  VisibilityCondition? get visibilityCondition;
  @override
  @JsonKey(fromJson: _conditionalNavigateListOrNull)
  List<ConditionalNavigateTo>? get conditionalNavigateTo;
  @override // New: AutoFillCondition list
  @JsonKey(fromJson: _autoFillConditionListOrNull)
  List<AutoFillCondition>? get autoFillCondition;
  @override
  @JsonKey(fromJson: _showAlertOrNull)
  ShowAlertPopUp? get showAlertPopUp;
  @override // Secondary action alert popup (e.g., for reject confirmation with comment)
  @JsonKey(fromJson: _showSecondaryAlertOrNull)
  ShowSecondaryAlertPopUp? get showSecondaryAlertPopUp;
  @override // Multi-entity tab configuration
  @JsonKey(fromJson: _multiEntityConfigOrNull)
  MultiEntityConfig? get multiEntityConfig;
  @override // Screenshot protection for this page
  bool? get preventScreenCapture;
  @override // Submit condition for pages - when true, form submits directly instead of navigating to next page
  @JsonKey(fromJson: _visibilityConditionOrNull)
  VisibilityCondition? get submitCondition;
  @override // Secondary action button label (e.g., "Decline" button alongside "Accept")
  String? get secondaryActionLabel;
  @override // Comparison config for scanner fields - enables duplicate detection against historical data
  @JsonKey(fromJson: _comparisonConfigOrNull)
  ComparisonConfig? get comparisonConfig;
  @override // Named placeholder substitution for labels (e.g., {ID}, {NAME})
  @JsonKey(fromJson: _labelPlaceHoldersOrNull)
  List<LabelPlaceHolder>? get labelPlaceHolders;
  @override // Named placeholder substitution for descriptions
  @JsonKey(fromJson: _labelPlaceHoldersOrNull)
  List<LabelPlaceHolder>? get descriptionPlaceHolders;
  @override // Render page label/description outside the card (before it)
  bool? get showLabelOutsideCard;
  @override // latLng fields: capture time after which Save is enabled whatever the accuracy
  @JsonKey(fromJson: _popupTimerOrNull)
  PopupTimer? get popupTimer;
  @override // Tap tracking for this page's or field's buttons, e.g.
// { "track": true, "id": "save_location", "buttons": ["next"] }.
// Read by FormsEngineEvents; no block = not tracked.
  Map<String, dynamic>? get analytics;
  @override
  @JsonKey(ignore: true)
  _$$PropertySchemaImplCopyWith<_$PropertySchemaImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ValidationRule _$ValidationRuleFromJson(Map<String, dynamic> json) {
  return _ValidationRule.fromJson(json);
}

/// @nodoc
mixin _$ValidationRule {
  String get type => throw _privateConstructorUsedError;
  dynamic get value => throw _privateConstructorUsedError;
  String? get message => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ValidationRuleCopyWith<ValidationRule> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ValidationRuleCopyWith<$Res> {
  factory $ValidationRuleCopyWith(
          ValidationRule value, $Res Function(ValidationRule) then) =
      _$ValidationRuleCopyWithImpl<$Res, ValidationRule>;
  @useResult
  $Res call({String type, dynamic value, String? message});
}

/// @nodoc
class _$ValidationRuleCopyWithImpl<$Res, $Val extends ValidationRule>
    implements $ValidationRuleCopyWith<$Res> {
  _$ValidationRuleCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? type = null,
    Object? value = freezed,
    Object? message = freezed,
  }) {
    return _then(_value.copyWith(
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      value: freezed == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as dynamic,
      message: freezed == message
          ? _value.message
          : message // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ValidationRuleImplCopyWith<$Res>
    implements $ValidationRuleCopyWith<$Res> {
  factory _$$ValidationRuleImplCopyWith(_$ValidationRuleImpl value,
          $Res Function(_$ValidationRuleImpl) then) =
      __$$ValidationRuleImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String type, dynamic value, String? message});
}

/// @nodoc
class __$$ValidationRuleImplCopyWithImpl<$Res>
    extends _$ValidationRuleCopyWithImpl<$Res, _$ValidationRuleImpl>
    implements _$$ValidationRuleImplCopyWith<$Res> {
  __$$ValidationRuleImplCopyWithImpl(
      _$ValidationRuleImpl _value, $Res Function(_$ValidationRuleImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? type = null,
    Object? value = freezed,
    Object? message = freezed,
  }) {
    return _then(_$ValidationRuleImpl(
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      value: freezed == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as dynamic,
      message: freezed == message
          ? _value.message
          : message // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ValidationRuleImpl implements _ValidationRule {
  const _$ValidationRuleImpl({required this.type, this.value, this.message});

  factory _$ValidationRuleImpl.fromJson(Map<String, dynamic> json) =>
      _$$ValidationRuleImplFromJson(json);

  @override
  final String type;
  @override
  final dynamic value;
  @override
  final String? message;

  @override
  String toString() {
    return 'ValidationRule(type: $type, value: $value, message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ValidationRuleImpl &&
            (identical(other.type, type) || other.type == type) &&
            const DeepCollectionEquality().equals(other.value, value) &&
            (identical(other.message, message) || other.message == message));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType, type, const DeepCollectionEquality().hash(value), message);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ValidationRuleImplCopyWith<_$ValidationRuleImpl> get copyWith =>
      __$$ValidationRuleImplCopyWithImpl<_$ValidationRuleImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ValidationRuleImplToJson(
      this,
    );
  }
}

abstract class _ValidationRule implements ValidationRule {
  const factory _ValidationRule(
      {required final String type,
      final dynamic value,
      final String? message}) = _$ValidationRuleImpl;

  factory _ValidationRule.fromJson(Map<String, dynamic> json) =
      _$ValidationRuleImpl.fromJson;

  @override
  String get type;
  @override
  dynamic get value;
  @override
  String? get message;
  @override
  @JsonKey(ignore: true)
  _$$ValidationRuleImplCopyWith<_$ValidationRuleImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

Option _$OptionFromJson(Map<String, dynamic> json) {
  return _Option.fromJson(json);
}

/// @nodoc
mixin _$Option {
  String get code => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $OptionCopyWith<Option> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $OptionCopyWith<$Res> {
  factory $OptionCopyWith(Option value, $Res Function(Option) then) =
      _$OptionCopyWithImpl<$Res, Option>;
  @useResult
  $Res call({String code, String name});
}

/// @nodoc
class _$OptionCopyWithImpl<$Res, $Val extends Option>
    implements $OptionCopyWith<$Res> {
  _$OptionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? name = null,
  }) {
    return _then(_value.copyWith(
      code: null == code
          ? _value.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$OptionImplCopyWith<$Res> implements $OptionCopyWith<$Res> {
  factory _$$OptionImplCopyWith(
          _$OptionImpl value, $Res Function(_$OptionImpl) then) =
      __$$OptionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String code, String name});
}

/// @nodoc
class __$$OptionImplCopyWithImpl<$Res>
    extends _$OptionCopyWithImpl<$Res, _$OptionImpl>
    implements _$$OptionImplCopyWith<$Res> {
  __$$OptionImplCopyWithImpl(
      _$OptionImpl _value, $Res Function(_$OptionImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? name = null,
  }) {
    return _then(_$OptionImpl(
      code: null == code
          ? _value.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$OptionImpl implements _Option {
  const _$OptionImpl({required this.code, required this.name});

  factory _$OptionImpl.fromJson(Map<String, dynamic> json) =>
      _$$OptionImplFromJson(json);

  @override
  final String code;
  @override
  final String name;

  @override
  String toString() {
    return 'Option(code: $code, name: $name)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$OptionImpl &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.name, name) || other.name == name));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, code, name);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$OptionImplCopyWith<_$OptionImpl> get copyWith =>
      __$$OptionImplCopyWithImpl<_$OptionImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$OptionImplToJson(
      this,
    );
  }
}

abstract class _Option implements Option {
  const factory _Option(
      {required final String code, required final String name}) = _$OptionImpl;

  factory _Option.fromJson(Map<String, dynamic> json) = _$OptionImpl.fromJson;

  @override
  String get code;
  @override
  String get name;
  @override
  @JsonKey(ignore: true)
  _$$OptionImplCopyWith<_$OptionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

DisplayBehavior _$DisplayBehaviorFromJson(Map<String, dynamic> json) {
  return _DisplayBehavior.fromJson(json);
}

/// @nodoc
mixin _$DisplayBehavior {
  FormulaBehavior get behavior => throw _privateConstructorUsedError;
  List<String>? get oneOf => throw _privateConstructorUsedError;
  List<String>? get allOf => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $DisplayBehaviorCopyWith<DisplayBehavior> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DisplayBehaviorCopyWith<$Res> {
  factory $DisplayBehaviorCopyWith(
          DisplayBehavior value, $Res Function(DisplayBehavior) then) =
      _$DisplayBehaviorCopyWithImpl<$Res, DisplayBehavior>;
  @useResult
  $Res call(
      {FormulaBehavior behavior, List<String>? oneOf, List<String>? allOf});
}

/// @nodoc
class _$DisplayBehaviorCopyWithImpl<$Res, $Val extends DisplayBehavior>
    implements $DisplayBehaviorCopyWith<$Res> {
  _$DisplayBehaviorCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? behavior = null,
    Object? oneOf = freezed,
    Object? allOf = freezed,
  }) {
    return _then(_value.copyWith(
      behavior: null == behavior
          ? _value.behavior
          : behavior // ignore: cast_nullable_to_non_nullable
              as FormulaBehavior,
      oneOf: freezed == oneOf
          ? _value.oneOf
          : oneOf // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      allOf: freezed == allOf
          ? _value.allOf
          : allOf // ignore: cast_nullable_to_non_nullable
              as List<String>?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$DisplayBehaviorImplCopyWith<$Res>
    implements $DisplayBehaviorCopyWith<$Res> {
  factory _$$DisplayBehaviorImplCopyWith(_$DisplayBehaviorImpl value,
          $Res Function(_$DisplayBehaviorImpl) then) =
      __$$DisplayBehaviorImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {FormulaBehavior behavior, List<String>? oneOf, List<String>? allOf});
}

/// @nodoc
class __$$DisplayBehaviorImplCopyWithImpl<$Res>
    extends _$DisplayBehaviorCopyWithImpl<$Res, _$DisplayBehaviorImpl>
    implements _$$DisplayBehaviorImplCopyWith<$Res> {
  __$$DisplayBehaviorImplCopyWithImpl(
      _$DisplayBehaviorImpl _value, $Res Function(_$DisplayBehaviorImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? behavior = null,
    Object? oneOf = freezed,
    Object? allOf = freezed,
  }) {
    return _then(_$DisplayBehaviorImpl(
      behavior: null == behavior
          ? _value.behavior
          : behavior // ignore: cast_nullable_to_non_nullable
              as FormulaBehavior,
      oneOf: freezed == oneOf
          ? _value._oneOf
          : oneOf // ignore: cast_nullable_to_non_nullable
              as List<String>?,
      allOf: freezed == allOf
          ? _value._allOf
          : allOf // ignore: cast_nullable_to_non_nullable
              as List<String>?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$DisplayBehaviorImpl implements _DisplayBehavior {
  const _$DisplayBehaviorImpl(
      {required this.behavior,
      final List<String>? oneOf,
      final List<String>? allOf})
      : _oneOf = oneOf,
        _allOf = allOf;

  factory _$DisplayBehaviorImpl.fromJson(Map<String, dynamic> json) =>
      _$$DisplayBehaviorImplFromJson(json);

  @override
  final FormulaBehavior behavior;
  final List<String>? _oneOf;
  @override
  List<String>? get oneOf {
    final value = _oneOf;
    if (value == null) return null;
    if (_oneOf is EqualUnmodifiableListView) return _oneOf;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  final List<String>? _allOf;
  @override
  List<String>? get allOf {
    final value = _allOf;
    if (value == null) return null;
    if (_allOf is EqualUnmodifiableListView) return _allOf;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  String toString() {
    return 'DisplayBehavior(behavior: $behavior, oneOf: $oneOf, allOf: $allOf)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DisplayBehaviorImpl &&
            (identical(other.behavior, behavior) ||
                other.behavior == behavior) &&
            const DeepCollectionEquality().equals(other._oneOf, _oneOf) &&
            const DeepCollectionEquality().equals(other._allOf, _allOf));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      behavior,
      const DeepCollectionEquality().hash(_oneOf),
      const DeepCollectionEquality().hash(_allOf));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$DisplayBehaviorImplCopyWith<_$DisplayBehaviorImpl> get copyWith =>
      __$$DisplayBehaviorImplCopyWithImpl<_$DisplayBehaviorImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DisplayBehaviorImplToJson(
      this,
    );
  }
}

abstract class _DisplayBehavior implements DisplayBehavior {
  const factory _DisplayBehavior(
      {required final FormulaBehavior behavior,
      final List<String>? oneOf,
      final List<String>? allOf}) = _$DisplayBehaviorImpl;

  factory _DisplayBehavior.fromJson(Map<String, dynamic> json) =
      _$DisplayBehaviorImpl.fromJson;

  @override
  FormulaBehavior get behavior;
  @override
  List<String>? get oneOf;
  @override
  List<String>? get allOf;
  @override
  @JsonKey(ignore: true)
  _$$DisplayBehaviorImplCopyWith<_$DisplayBehaviorImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

NavigateToConfig _$NavigateToConfigFromJson(Map<String, dynamic> json) {
  return _NavigateToConfig.fromJson(json);
}

/// @nodoc
mixin _$NavigateToConfig {
  String get type => throw _privateConstructorUsedError; // "template" or "form"
  String get name => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $NavigateToConfigCopyWith<NavigateToConfig> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $NavigateToConfigCopyWith<$Res> {
  factory $NavigateToConfigCopyWith(
          NavigateToConfig value, $Res Function(NavigateToConfig) then) =
      _$NavigateToConfigCopyWithImpl<$Res, NavigateToConfig>;
  @useResult
  $Res call({String type, String name});
}

/// @nodoc
class _$NavigateToConfigCopyWithImpl<$Res, $Val extends NavigateToConfig>
    implements $NavigateToConfigCopyWith<$Res> {
  _$NavigateToConfigCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? type = null,
    Object? name = null,
  }) {
    return _then(_value.copyWith(
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$NavigateToConfigImplCopyWith<$Res>
    implements $NavigateToConfigCopyWith<$Res> {
  factory _$$NavigateToConfigImplCopyWith(_$NavigateToConfigImpl value,
          $Res Function(_$NavigateToConfigImpl) then) =
      __$$NavigateToConfigImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String type, String name});
}

/// @nodoc
class __$$NavigateToConfigImplCopyWithImpl<$Res>
    extends _$NavigateToConfigCopyWithImpl<$Res, _$NavigateToConfigImpl>
    implements _$$NavigateToConfigImplCopyWith<$Res> {
  __$$NavigateToConfigImplCopyWithImpl(_$NavigateToConfigImpl _value,
      $Res Function(_$NavigateToConfigImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? type = null,
    Object? name = null,
  }) {
    return _then(_$NavigateToConfigImpl(
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$NavigateToConfigImpl implements _NavigateToConfig {
  const _$NavigateToConfigImpl({required this.type, required this.name});

  factory _$NavigateToConfigImpl.fromJson(Map<String, dynamic> json) =>
      _$$NavigateToConfigImplFromJson(json);

  @override
  final String type;
// "template" or "form"
  @override
  final String name;

  @override
  String toString() {
    return 'NavigateToConfig(type: $type, name: $name)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$NavigateToConfigImpl &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.name, name) || other.name == name));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, type, name);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$NavigateToConfigImplCopyWith<_$NavigateToConfigImpl> get copyWith =>
      __$$NavigateToConfigImplCopyWithImpl<_$NavigateToConfigImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$NavigateToConfigImplToJson(
      this,
    );
  }
}

abstract class _NavigateToConfig implements NavigateToConfig {
  const factory _NavigateToConfig(
      {required final String type,
      required final String name}) = _$NavigateToConfigImpl;

  factory _NavigateToConfig.fromJson(Map<String, dynamic> json) =
      _$NavigateToConfigImpl.fromJson;

  @override
  String get type;
  @override // "template" or "form"
  String get name;
  @override
  @JsonKey(ignore: true)
  _$$NavigateToConfigImplCopyWith<_$NavigateToConfigImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

VisibilityCondition _$VisibilityConditionFromJson(Map<String, dynamic> json) {
  return _VisibilityCondition.fromJson(json);
}

/// @nodoc
mixin _$VisibilityCondition {
  List<VisibilityExpression> get expression =>
      throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $VisibilityConditionCopyWith<VisibilityCondition> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $VisibilityConditionCopyWith<$Res> {
  factory $VisibilityConditionCopyWith(
          VisibilityCondition value, $Res Function(VisibilityCondition) then) =
      _$VisibilityConditionCopyWithImpl<$Res, VisibilityCondition>;
  @useResult
  $Res call({List<VisibilityExpression> expression});
}

/// @nodoc
class _$VisibilityConditionCopyWithImpl<$Res, $Val extends VisibilityCondition>
    implements $VisibilityConditionCopyWith<$Res> {
  _$VisibilityConditionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? expression = null,
  }) {
    return _then(_value.copyWith(
      expression: null == expression
          ? _value.expression
          : expression // ignore: cast_nullable_to_non_nullable
              as List<VisibilityExpression>,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$VisibilityConditionImplCopyWith<$Res>
    implements $VisibilityConditionCopyWith<$Res> {
  factory _$$VisibilityConditionImplCopyWith(_$VisibilityConditionImpl value,
          $Res Function(_$VisibilityConditionImpl) then) =
      __$$VisibilityConditionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({List<VisibilityExpression> expression});
}

/// @nodoc
class __$$VisibilityConditionImplCopyWithImpl<$Res>
    extends _$VisibilityConditionCopyWithImpl<$Res, _$VisibilityConditionImpl>
    implements _$$VisibilityConditionImplCopyWith<$Res> {
  __$$VisibilityConditionImplCopyWithImpl(_$VisibilityConditionImpl _value,
      $Res Function(_$VisibilityConditionImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? expression = null,
  }) {
    return _then(_$VisibilityConditionImpl(
      expression: null == expression
          ? _value._expression
          : expression // ignore: cast_nullable_to_non_nullable
              as List<VisibilityExpression>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$VisibilityConditionImpl implements _VisibilityCondition {
  const _$VisibilityConditionImpl(
      {required final List<VisibilityExpression> expression})
      : _expression = expression;

  factory _$VisibilityConditionImpl.fromJson(Map<String, dynamic> json) =>
      _$$VisibilityConditionImplFromJson(json);

  final List<VisibilityExpression> _expression;
  @override
  List<VisibilityExpression> get expression {
    if (_expression is EqualUnmodifiableListView) return _expression;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_expression);
  }

  @override
  String toString() {
    return 'VisibilityCondition(expression: $expression)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$VisibilityConditionImpl &&
            const DeepCollectionEquality()
                .equals(other._expression, _expression));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType, const DeepCollectionEquality().hash(_expression));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$VisibilityConditionImplCopyWith<_$VisibilityConditionImpl> get copyWith =>
      __$$VisibilityConditionImplCopyWithImpl<_$VisibilityConditionImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$VisibilityConditionImplToJson(
      this,
    );
  }
}

abstract class _VisibilityCondition implements VisibilityCondition {
  const factory _VisibilityCondition(
          {required final List<VisibilityExpression> expression}) =
      _$VisibilityConditionImpl;

  factory _VisibilityCondition.fromJson(Map<String, dynamic> json) =
      _$VisibilityConditionImpl.fromJson;

  @override
  List<VisibilityExpression> get expression;
  @override
  @JsonKey(ignore: true)
  _$$VisibilityConditionImplCopyWith<_$VisibilityConditionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

VisibilityExpression _$VisibilityExpressionFromJson(Map<String, dynamic> json) {
  return _VisibilityExpression.fromJson(json);
}

/// @nodoc
mixin _$VisibilityExpression {
  String get condition => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $VisibilityExpressionCopyWith<VisibilityExpression> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $VisibilityExpressionCopyWith<$Res> {
  factory $VisibilityExpressionCopyWith(VisibilityExpression value,
          $Res Function(VisibilityExpression) then) =
      _$VisibilityExpressionCopyWithImpl<$Res, VisibilityExpression>;
  @useResult
  $Res call({String condition});
}

/// @nodoc
class _$VisibilityExpressionCopyWithImpl<$Res,
        $Val extends VisibilityExpression>
    implements $VisibilityExpressionCopyWith<$Res> {
  _$VisibilityExpressionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? condition = null,
  }) {
    return _then(_value.copyWith(
      condition: null == condition
          ? _value.condition
          : condition // ignore: cast_nullable_to_non_nullable
              as String,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$VisibilityExpressionImplCopyWith<$Res>
    implements $VisibilityExpressionCopyWith<$Res> {
  factory _$$VisibilityExpressionImplCopyWith(_$VisibilityExpressionImpl value,
          $Res Function(_$VisibilityExpressionImpl) then) =
      __$$VisibilityExpressionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String condition});
}

/// @nodoc
class __$$VisibilityExpressionImplCopyWithImpl<$Res>
    extends _$VisibilityExpressionCopyWithImpl<$Res, _$VisibilityExpressionImpl>
    implements _$$VisibilityExpressionImplCopyWith<$Res> {
  __$$VisibilityExpressionImplCopyWithImpl(_$VisibilityExpressionImpl _value,
      $Res Function(_$VisibilityExpressionImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? condition = null,
  }) {
    return _then(_$VisibilityExpressionImpl(
      condition: null == condition
          ? _value.condition
          : condition // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$VisibilityExpressionImpl implements _VisibilityExpression {
  const _$VisibilityExpressionImpl({required this.condition});

  factory _$VisibilityExpressionImpl.fromJson(Map<String, dynamic> json) =>
      _$$VisibilityExpressionImplFromJson(json);

  @override
  final String condition;

  @override
  String toString() {
    return 'VisibilityExpression(condition: $condition)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$VisibilityExpressionImpl &&
            (identical(other.condition, condition) ||
                other.condition == condition));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, condition);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$VisibilityExpressionImplCopyWith<_$VisibilityExpressionImpl>
      get copyWith =>
          __$$VisibilityExpressionImplCopyWithImpl<_$VisibilityExpressionImpl>(
              this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$VisibilityExpressionImplToJson(
      this,
    );
  }
}

abstract class _VisibilityExpression implements VisibilityExpression {
  const factory _VisibilityExpression({required final String condition}) =
      _$VisibilityExpressionImpl;

  factory _VisibilityExpression.fromJson(Map<String, dynamic> json) =
      _$VisibilityExpressionImpl.fromJson;

  @override
  String get condition;
  @override
  @JsonKey(ignore: true)
  _$$VisibilityExpressionImplCopyWith<_$VisibilityExpressionImpl>
      get copyWith => throw _privateConstructorUsedError;
}

ConditionalNavigateTo _$ConditionalNavigateToFromJson(
    Map<String, dynamic> json) {
  return _ConditionalNavigateTo.fromJson(json);
}

/// @nodoc
mixin _$ConditionalNavigateTo {
  String get condition => throw _privateConstructorUsedError;
  NavigateToConfig get navigateTo => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ConditionalNavigateToCopyWith<ConditionalNavigateTo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ConditionalNavigateToCopyWith<$Res> {
  factory $ConditionalNavigateToCopyWith(ConditionalNavigateTo value,
          $Res Function(ConditionalNavigateTo) then) =
      _$ConditionalNavigateToCopyWithImpl<$Res, ConditionalNavigateTo>;
  @useResult
  $Res call({String condition, NavigateToConfig navigateTo});

  $NavigateToConfigCopyWith<$Res> get navigateTo;
}

/// @nodoc
class _$ConditionalNavigateToCopyWithImpl<$Res,
        $Val extends ConditionalNavigateTo>
    implements $ConditionalNavigateToCopyWith<$Res> {
  _$ConditionalNavigateToCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? condition = null,
    Object? navigateTo = null,
  }) {
    return _then(_value.copyWith(
      condition: null == condition
          ? _value.condition
          : condition // ignore: cast_nullable_to_non_nullable
              as String,
      navigateTo: null == navigateTo
          ? _value.navigateTo
          : navigateTo // ignore: cast_nullable_to_non_nullable
              as NavigateToConfig,
    ) as $Val);
  }

  @override
  @pragma('vm:prefer-inline')
  $NavigateToConfigCopyWith<$Res> get navigateTo {
    return $NavigateToConfigCopyWith<$Res>(_value.navigateTo, (value) {
      return _then(_value.copyWith(navigateTo: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ConditionalNavigateToImplCopyWith<$Res>
    implements $ConditionalNavigateToCopyWith<$Res> {
  factory _$$ConditionalNavigateToImplCopyWith(
          _$ConditionalNavigateToImpl value,
          $Res Function(_$ConditionalNavigateToImpl) then) =
      __$$ConditionalNavigateToImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String condition, NavigateToConfig navigateTo});

  @override
  $NavigateToConfigCopyWith<$Res> get navigateTo;
}

/// @nodoc
class __$$ConditionalNavigateToImplCopyWithImpl<$Res>
    extends _$ConditionalNavigateToCopyWithImpl<$Res,
        _$ConditionalNavigateToImpl>
    implements _$$ConditionalNavigateToImplCopyWith<$Res> {
  __$$ConditionalNavigateToImplCopyWithImpl(_$ConditionalNavigateToImpl _value,
      $Res Function(_$ConditionalNavigateToImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? condition = null,
    Object? navigateTo = null,
  }) {
    return _then(_$ConditionalNavigateToImpl(
      condition: null == condition
          ? _value.condition
          : condition // ignore: cast_nullable_to_non_nullable
              as String,
      navigateTo: null == navigateTo
          ? _value.navigateTo
          : navigateTo // ignore: cast_nullable_to_non_nullable
              as NavigateToConfig,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ConditionalNavigateToImpl implements _ConditionalNavigateTo {
  const _$ConditionalNavigateToImpl(
      {required this.condition, required this.navigateTo});

  factory _$ConditionalNavigateToImpl.fromJson(Map<String, dynamic> json) =>
      _$$ConditionalNavigateToImplFromJson(json);

  @override
  final String condition;
  @override
  final NavigateToConfig navigateTo;

  @override
  String toString() {
    return 'ConditionalNavigateTo(condition: $condition, navigateTo: $navigateTo)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ConditionalNavigateToImpl &&
            (identical(other.condition, condition) ||
                other.condition == condition) &&
            (identical(other.navigateTo, navigateTo) ||
                other.navigateTo == navigateTo));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, condition, navigateTo);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ConditionalNavigateToImplCopyWith<_$ConditionalNavigateToImpl>
      get copyWith => __$$ConditionalNavigateToImplCopyWithImpl<
          _$ConditionalNavigateToImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ConditionalNavigateToImplToJson(
      this,
    );
  }
}

abstract class _ConditionalNavigateTo implements ConditionalNavigateTo {
  const factory _ConditionalNavigateTo(
          {required final String condition,
          required final NavigateToConfig navigateTo}) =
      _$ConditionalNavigateToImpl;

  factory _ConditionalNavigateTo.fromJson(Map<String, dynamic> json) =
      _$ConditionalNavigateToImpl.fromJson;

  @override
  String get condition;
  @override
  NavigateToConfig get navigateTo;
  @override
  @JsonKey(ignore: true)
  _$$ConditionalNavigateToImplCopyWith<_$ConditionalNavigateToImpl>
      get copyWith => throw _privateConstructorUsedError;
}

AutoFillCondition _$AutoFillConditionFromJson(Map<String, dynamic> json) {
  return _AutoFillCondition.fromJson(json);
}

/// @nodoc
mixin _$AutoFillCondition {
  String get expression => throw _privateConstructorUsedError;
  dynamic get value => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $AutoFillConditionCopyWith<AutoFillCondition> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AutoFillConditionCopyWith<$Res> {
  factory $AutoFillConditionCopyWith(
          AutoFillCondition value, $Res Function(AutoFillCondition) then) =
      _$AutoFillConditionCopyWithImpl<$Res, AutoFillCondition>;
  @useResult
  $Res call({String expression, dynamic value});
}

/// @nodoc
class _$AutoFillConditionCopyWithImpl<$Res, $Val extends AutoFillCondition>
    implements $AutoFillConditionCopyWith<$Res> {
  _$AutoFillConditionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? expression = null,
    Object? value = freezed,
  }) {
    return _then(_value.copyWith(
      expression: null == expression
          ? _value.expression
          : expression // ignore: cast_nullable_to_non_nullable
              as String,
      value: freezed == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as dynamic,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$AutoFillConditionImplCopyWith<$Res>
    implements $AutoFillConditionCopyWith<$Res> {
  factory _$$AutoFillConditionImplCopyWith(_$AutoFillConditionImpl value,
          $Res Function(_$AutoFillConditionImpl) then) =
      __$$AutoFillConditionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String expression, dynamic value});
}

/// @nodoc
class __$$AutoFillConditionImplCopyWithImpl<$Res>
    extends _$AutoFillConditionCopyWithImpl<$Res, _$AutoFillConditionImpl>
    implements _$$AutoFillConditionImplCopyWith<$Res> {
  __$$AutoFillConditionImplCopyWithImpl(_$AutoFillConditionImpl _value,
      $Res Function(_$AutoFillConditionImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? expression = null,
    Object? value = freezed,
  }) {
    return _then(_$AutoFillConditionImpl(
      expression: null == expression
          ? _value.expression
          : expression // ignore: cast_nullable_to_non_nullable
              as String,
      value: freezed == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as dynamic,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$AutoFillConditionImpl implements _AutoFillCondition {
  const _$AutoFillConditionImpl(
      {required this.expression, required this.value});

  factory _$AutoFillConditionImpl.fromJson(Map<String, dynamic> json) =>
      _$$AutoFillConditionImplFromJson(json);

  @override
  final String expression;
  @override
  final dynamic value;

  @override
  String toString() {
    return 'AutoFillCondition(expression: $expression, value: $value)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AutoFillConditionImpl &&
            (identical(other.expression, expression) ||
                other.expression == expression) &&
            const DeepCollectionEquality().equals(other.value, value));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType, expression, const DeepCollectionEquality().hash(value));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$AutoFillConditionImplCopyWith<_$AutoFillConditionImpl> get copyWith =>
      __$$AutoFillConditionImplCopyWithImpl<_$AutoFillConditionImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$AutoFillConditionImplToJson(
      this,
    );
  }
}

abstract class _AutoFillCondition implements AutoFillCondition {
  const factory _AutoFillCondition(
      {required final String expression,
      required final dynamic value}) = _$AutoFillConditionImpl;

  factory _AutoFillCondition.fromJson(Map<String, dynamic> json) =
      _$AutoFillConditionImpl.fromJson;

  @override
  String get expression;
  @override
  dynamic get value;
  @override
  @JsonKey(ignore: true)
  _$$AutoFillConditionImplCopyWith<_$AutoFillConditionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ShowAlertPopUp _$ShowAlertPopUpFromJson(Map<String, dynamic> json) {
  return _ShowAlertPopUp.fromJson(json);
}

/// @nodoc
mixin _$ShowAlertPopUp {
  String get title => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError; // optional
  String get primaryActionLabel => throw _privateConstructorUsedError;
  String get secondaryActionLabel => throw _privateConstructorUsedError;
  List<AlertCondition>? get conditions => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ShowAlertPopUpCopyWith<ShowAlertPopUp> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ShowAlertPopUpCopyWith<$Res> {
  factory $ShowAlertPopUpCopyWith(
          ShowAlertPopUp value, $Res Function(ShowAlertPopUp) then) =
      _$ShowAlertPopUpCopyWithImpl<$Res, ShowAlertPopUp>;
  @useResult
  $Res call(
      {String title,
      String? description,
      String primaryActionLabel,
      String secondaryActionLabel,
      List<AlertCondition>? conditions});
}

/// @nodoc
class _$ShowAlertPopUpCopyWithImpl<$Res, $Val extends ShowAlertPopUp>
    implements $ShowAlertPopUpCopyWith<$Res> {
  _$ShowAlertPopUpCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = null,
    Object? description = freezed,
    Object? primaryActionLabel = null,
    Object? secondaryActionLabel = null,
    Object? conditions = freezed,
  }) {
    return _then(_value.copyWith(
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      primaryActionLabel: null == primaryActionLabel
          ? _value.primaryActionLabel
          : primaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String,
      secondaryActionLabel: null == secondaryActionLabel
          ? _value.secondaryActionLabel
          : secondaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String,
      conditions: freezed == conditions
          ? _value.conditions
          : conditions // ignore: cast_nullable_to_non_nullable
              as List<AlertCondition>?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ShowAlertPopUpImplCopyWith<$Res>
    implements $ShowAlertPopUpCopyWith<$Res> {
  factory _$$ShowAlertPopUpImplCopyWith(_$ShowAlertPopUpImpl value,
          $Res Function(_$ShowAlertPopUpImpl) then) =
      __$$ShowAlertPopUpImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String title,
      String? description,
      String primaryActionLabel,
      String secondaryActionLabel,
      List<AlertCondition>? conditions});
}

/// @nodoc
class __$$ShowAlertPopUpImplCopyWithImpl<$Res>
    extends _$ShowAlertPopUpCopyWithImpl<$Res, _$ShowAlertPopUpImpl>
    implements _$$ShowAlertPopUpImplCopyWith<$Res> {
  __$$ShowAlertPopUpImplCopyWithImpl(
      _$ShowAlertPopUpImpl _value, $Res Function(_$ShowAlertPopUpImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = null,
    Object? description = freezed,
    Object? primaryActionLabel = null,
    Object? secondaryActionLabel = null,
    Object? conditions = freezed,
  }) {
    return _then(_$ShowAlertPopUpImpl(
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      primaryActionLabel: null == primaryActionLabel
          ? _value.primaryActionLabel
          : primaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String,
      secondaryActionLabel: null == secondaryActionLabel
          ? _value.secondaryActionLabel
          : secondaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String,
      conditions: freezed == conditions
          ? _value._conditions
          : conditions // ignore: cast_nullable_to_non_nullable
              as List<AlertCondition>?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ShowAlertPopUpImpl implements _ShowAlertPopUp {
  const _$ShowAlertPopUpImpl(
      {required this.title,
      this.description,
      required this.primaryActionLabel,
      required this.secondaryActionLabel,
      final List<AlertCondition>? conditions})
      : _conditions = conditions;

  factory _$ShowAlertPopUpImpl.fromJson(Map<String, dynamic> json) =>
      _$$ShowAlertPopUpImplFromJson(json);

  @override
  final String title;
  @override
  final String? description;
// optional
  @override
  final String primaryActionLabel;
  @override
  final String secondaryActionLabel;
  final List<AlertCondition>? _conditions;
  @override
  List<AlertCondition>? get conditions {
    final value = _conditions;
    if (value == null) return null;
    if (_conditions is EqualUnmodifiableListView) return _conditions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  String toString() {
    return 'ShowAlertPopUp(title: $title, description: $description, primaryActionLabel: $primaryActionLabel, secondaryActionLabel: $secondaryActionLabel, conditions: $conditions)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ShowAlertPopUpImpl &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.primaryActionLabel, primaryActionLabel) ||
                other.primaryActionLabel == primaryActionLabel) &&
            (identical(other.secondaryActionLabel, secondaryActionLabel) ||
                other.secondaryActionLabel == secondaryActionLabel) &&
            const DeepCollectionEquality()
                .equals(other._conditions, _conditions));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      title,
      description,
      primaryActionLabel,
      secondaryActionLabel,
      const DeepCollectionEquality().hash(_conditions));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ShowAlertPopUpImplCopyWith<_$ShowAlertPopUpImpl> get copyWith =>
      __$$ShowAlertPopUpImplCopyWithImpl<_$ShowAlertPopUpImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ShowAlertPopUpImplToJson(
      this,
    );
  }
}

abstract class _ShowAlertPopUp implements ShowAlertPopUp {
  const factory _ShowAlertPopUp(
      {required final String title,
      final String? description,
      required final String primaryActionLabel,
      required final String secondaryActionLabel,
      final List<AlertCondition>? conditions}) = _$ShowAlertPopUpImpl;

  factory _ShowAlertPopUp.fromJson(Map<String, dynamic> json) =
      _$ShowAlertPopUpImpl.fromJson;

  @override
  String get title;
  @override
  String? get description;
  @override // optional
  String get primaryActionLabel;
  @override
  String get secondaryActionLabel;
  @override
  List<AlertCondition>? get conditions;
  @override
  @JsonKey(ignore: true)
  _$$ShowAlertPopUpImplCopyWith<_$ShowAlertPopUpImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

PopupTimer _$PopupTimerFromJson(Map<String, dynamic> json) {
  return _PopupTimer.fromJson(json);
}

/// @nodoc
mixin _$PopupTimer {
  @JsonKey(fromJson: _boolOrNull)
  bool? get enabled => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _timerPartOrNull)
  int? get minutes => throw _privateConstructorUsedError;
  @JsonKey(fromJson: _timerPartOrNull)
  int? get seconds => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $PopupTimerCopyWith<PopupTimer> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PopupTimerCopyWith<$Res> {
  factory $PopupTimerCopyWith(
          PopupTimer value, $Res Function(PopupTimer) then) =
      _$PopupTimerCopyWithImpl<$Res, PopupTimer>;
  @useResult
  $Res call(
      {@JsonKey(fromJson: _boolOrNull) bool? enabled,
      @JsonKey(fromJson: _timerPartOrNull) int? minutes,
      @JsonKey(fromJson: _timerPartOrNull) int? seconds});
}

/// @nodoc
class _$PopupTimerCopyWithImpl<$Res, $Val extends PopupTimer>
    implements $PopupTimerCopyWith<$Res> {
  _$PopupTimerCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? enabled = freezed,
    Object? minutes = freezed,
    Object? seconds = freezed,
  }) {
    return _then(_value.copyWith(
      enabled: freezed == enabled
          ? _value.enabled
          : enabled // ignore: cast_nullable_to_non_nullable
              as bool?,
      minutes: freezed == minutes
          ? _value.minutes
          : minutes // ignore: cast_nullable_to_non_nullable
              as int?,
      seconds: freezed == seconds
          ? _value.seconds
          : seconds // ignore: cast_nullable_to_non_nullable
              as int?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$PopupTimerImplCopyWith<$Res>
    implements $PopupTimerCopyWith<$Res> {
  factory _$$PopupTimerImplCopyWith(
          _$PopupTimerImpl value, $Res Function(_$PopupTimerImpl) then) =
      __$$PopupTimerImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {@JsonKey(fromJson: _boolOrNull) bool? enabled,
      @JsonKey(fromJson: _timerPartOrNull) int? minutes,
      @JsonKey(fromJson: _timerPartOrNull) int? seconds});
}

/// @nodoc
class __$$PopupTimerImplCopyWithImpl<$Res>
    extends _$PopupTimerCopyWithImpl<$Res, _$PopupTimerImpl>
    implements _$$PopupTimerImplCopyWith<$Res> {
  __$$PopupTimerImplCopyWithImpl(
      _$PopupTimerImpl _value, $Res Function(_$PopupTimerImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? enabled = freezed,
    Object? minutes = freezed,
    Object? seconds = freezed,
  }) {
    return _then(_$PopupTimerImpl(
      enabled: freezed == enabled
          ? _value.enabled
          : enabled // ignore: cast_nullable_to_non_nullable
              as bool?,
      minutes: freezed == minutes
          ? _value.minutes
          : minutes // ignore: cast_nullable_to_non_nullable
              as int?,
      seconds: freezed == seconds
          ? _value.seconds
          : seconds // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$PopupTimerImpl extends _PopupTimer {
  const _$PopupTimerImpl(
      {@JsonKey(fromJson: _boolOrNull) this.enabled,
      @JsonKey(fromJson: _timerPartOrNull) this.minutes,
      @JsonKey(fromJson: _timerPartOrNull) this.seconds})
      : super._();

  factory _$PopupTimerImpl.fromJson(Map<String, dynamic> json) =>
      _$$PopupTimerImplFromJson(json);

  @override
  @JsonKey(fromJson: _boolOrNull)
  final bool? enabled;
  @override
  @JsonKey(fromJson: _timerPartOrNull)
  final int? minutes;
  @override
  @JsonKey(fromJson: _timerPartOrNull)
  final int? seconds;

  @override
  String toString() {
    return 'PopupTimer(enabled: $enabled, minutes: $minutes, seconds: $seconds)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$PopupTimerImpl &&
            (identical(other.enabled, enabled) || other.enabled == enabled) &&
            (identical(other.minutes, minutes) || other.minutes == minutes) &&
            (identical(other.seconds, seconds) || other.seconds == seconds));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, enabled, minutes, seconds);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$PopupTimerImplCopyWith<_$PopupTimerImpl> get copyWith =>
      __$$PopupTimerImplCopyWithImpl<_$PopupTimerImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$PopupTimerImplToJson(
      this,
    );
  }
}

abstract class _PopupTimer extends PopupTimer {
  const factory _PopupTimer(
          {@JsonKey(fromJson: _boolOrNull) final bool? enabled,
          @JsonKey(fromJson: _timerPartOrNull) final int? minutes,
          @JsonKey(fromJson: _timerPartOrNull) final int? seconds}) =
      _$PopupTimerImpl;
  const _PopupTimer._() : super._();

  factory _PopupTimer.fromJson(Map<String, dynamic> json) =
      _$PopupTimerImpl.fromJson;

  @override
  @JsonKey(fromJson: _boolOrNull)
  bool? get enabled;
  @override
  @JsonKey(fromJson: _timerPartOrNull)
  int? get minutes;
  @override
  @JsonKey(fromJson: _timerPartOrNull)
  int? get seconds;
  @override
  @JsonKey(ignore: true)
  _$$PopupTimerImplCopyWith<_$PopupTimerImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ShowSecondaryAlertPopUp _$ShowSecondaryAlertPopUpFromJson(
    Map<String, dynamic> json) {
  return _ShowSecondaryAlertPopUp.fromJson(json);
}

/// @nodoc
mixin _$ShowSecondaryAlertPopUp {
  String get title => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  String get primaryActionLabel => throw _privateConstructorUsedError;
  String get secondaryActionLabel => throw _privateConstructorUsedError;
  List<AlertCondition>? get conditions =>
      throw _privateConstructorUsedError; // Body fields for form inputs inside the popup (e.g., mandatory comment)
  List<SecondaryAlertBodyField>? get body => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ShowSecondaryAlertPopUpCopyWith<ShowSecondaryAlertPopUp> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ShowSecondaryAlertPopUpCopyWith<$Res> {
  factory $ShowSecondaryAlertPopUpCopyWith(ShowSecondaryAlertPopUp value,
          $Res Function(ShowSecondaryAlertPopUp) then) =
      _$ShowSecondaryAlertPopUpCopyWithImpl<$Res, ShowSecondaryAlertPopUp>;
  @useResult
  $Res call(
      {String title,
      String? description,
      String primaryActionLabel,
      String secondaryActionLabel,
      List<AlertCondition>? conditions,
      List<SecondaryAlertBodyField>? body});
}

/// @nodoc
class _$ShowSecondaryAlertPopUpCopyWithImpl<$Res,
        $Val extends ShowSecondaryAlertPopUp>
    implements $ShowSecondaryAlertPopUpCopyWith<$Res> {
  _$ShowSecondaryAlertPopUpCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = null,
    Object? description = freezed,
    Object? primaryActionLabel = null,
    Object? secondaryActionLabel = null,
    Object? conditions = freezed,
    Object? body = freezed,
  }) {
    return _then(_value.copyWith(
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      primaryActionLabel: null == primaryActionLabel
          ? _value.primaryActionLabel
          : primaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String,
      secondaryActionLabel: null == secondaryActionLabel
          ? _value.secondaryActionLabel
          : secondaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String,
      conditions: freezed == conditions
          ? _value.conditions
          : conditions // ignore: cast_nullable_to_non_nullable
              as List<AlertCondition>?,
      body: freezed == body
          ? _value.body
          : body // ignore: cast_nullable_to_non_nullable
              as List<SecondaryAlertBodyField>?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ShowSecondaryAlertPopUpImplCopyWith<$Res>
    implements $ShowSecondaryAlertPopUpCopyWith<$Res> {
  factory _$$ShowSecondaryAlertPopUpImplCopyWith(
          _$ShowSecondaryAlertPopUpImpl value,
          $Res Function(_$ShowSecondaryAlertPopUpImpl) then) =
      __$$ShowSecondaryAlertPopUpImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String title,
      String? description,
      String primaryActionLabel,
      String secondaryActionLabel,
      List<AlertCondition>? conditions,
      List<SecondaryAlertBodyField>? body});
}

/// @nodoc
class __$$ShowSecondaryAlertPopUpImplCopyWithImpl<$Res>
    extends _$ShowSecondaryAlertPopUpCopyWithImpl<$Res,
        _$ShowSecondaryAlertPopUpImpl>
    implements _$$ShowSecondaryAlertPopUpImplCopyWith<$Res> {
  __$$ShowSecondaryAlertPopUpImplCopyWithImpl(
      _$ShowSecondaryAlertPopUpImpl _value,
      $Res Function(_$ShowSecondaryAlertPopUpImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = null,
    Object? description = freezed,
    Object? primaryActionLabel = null,
    Object? secondaryActionLabel = null,
    Object? conditions = freezed,
    Object? body = freezed,
  }) {
    return _then(_$ShowSecondaryAlertPopUpImpl(
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      primaryActionLabel: null == primaryActionLabel
          ? _value.primaryActionLabel
          : primaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String,
      secondaryActionLabel: null == secondaryActionLabel
          ? _value.secondaryActionLabel
          : secondaryActionLabel // ignore: cast_nullable_to_non_nullable
              as String,
      conditions: freezed == conditions
          ? _value._conditions
          : conditions // ignore: cast_nullable_to_non_nullable
              as List<AlertCondition>?,
      body: freezed == body
          ? _value._body
          : body // ignore: cast_nullable_to_non_nullable
              as List<SecondaryAlertBodyField>?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ShowSecondaryAlertPopUpImpl implements _ShowSecondaryAlertPopUp {
  const _$ShowSecondaryAlertPopUpImpl(
      {required this.title,
      this.description,
      required this.primaryActionLabel,
      required this.secondaryActionLabel,
      final List<AlertCondition>? conditions,
      final List<SecondaryAlertBodyField>? body})
      : _conditions = conditions,
        _body = body;

  factory _$ShowSecondaryAlertPopUpImpl.fromJson(Map<String, dynamic> json) =>
      _$$ShowSecondaryAlertPopUpImplFromJson(json);

  @override
  final String title;
  @override
  final String? description;
  @override
  final String primaryActionLabel;
  @override
  final String secondaryActionLabel;
  final List<AlertCondition>? _conditions;
  @override
  List<AlertCondition>? get conditions {
    final value = _conditions;
    if (value == null) return null;
    if (_conditions is EqualUnmodifiableListView) return _conditions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

// Body fields for form inputs inside the popup (e.g., mandatory comment)
  final List<SecondaryAlertBodyField>? _body;
// Body fields for form inputs inside the popup (e.g., mandatory comment)
  @override
  List<SecondaryAlertBodyField>? get body {
    final value = _body;
    if (value == null) return null;
    if (_body is EqualUnmodifiableListView) return _body;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  String toString() {
    return 'ShowSecondaryAlertPopUp(title: $title, description: $description, primaryActionLabel: $primaryActionLabel, secondaryActionLabel: $secondaryActionLabel, conditions: $conditions, body: $body)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ShowSecondaryAlertPopUpImpl &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.primaryActionLabel, primaryActionLabel) ||
                other.primaryActionLabel == primaryActionLabel) &&
            (identical(other.secondaryActionLabel, secondaryActionLabel) ||
                other.secondaryActionLabel == secondaryActionLabel) &&
            const DeepCollectionEquality()
                .equals(other._conditions, _conditions) &&
            const DeepCollectionEquality().equals(other._body, _body));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      title,
      description,
      primaryActionLabel,
      secondaryActionLabel,
      const DeepCollectionEquality().hash(_conditions),
      const DeepCollectionEquality().hash(_body));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ShowSecondaryAlertPopUpImplCopyWith<_$ShowSecondaryAlertPopUpImpl>
      get copyWith => __$$ShowSecondaryAlertPopUpImplCopyWithImpl<
          _$ShowSecondaryAlertPopUpImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ShowSecondaryAlertPopUpImplToJson(
      this,
    );
  }
}

abstract class _ShowSecondaryAlertPopUp implements ShowSecondaryAlertPopUp {
  const factory _ShowSecondaryAlertPopUp(
          {required final String title,
          final String? description,
          required final String primaryActionLabel,
          required final String secondaryActionLabel,
          final List<AlertCondition>? conditions,
          final List<SecondaryAlertBodyField>? body}) =
      _$ShowSecondaryAlertPopUpImpl;

  factory _ShowSecondaryAlertPopUp.fromJson(Map<String, dynamic> json) =
      _$ShowSecondaryAlertPopUpImpl.fromJson;

  @override
  String get title;
  @override
  String? get description;
  @override
  String get primaryActionLabel;
  @override
  String get secondaryActionLabel;
  @override
  List<AlertCondition>? get conditions;
  @override // Body fields for form inputs inside the popup (e.g., mandatory comment)
  List<SecondaryAlertBodyField>? get body;
  @override
  @JsonKey(ignore: true)
  _$$ShowSecondaryAlertPopUpImplCopyWith<_$ShowSecondaryAlertPopUpImpl>
      get copyWith => throw _privateConstructorUsedError;
}

SecondaryAlertBodyField _$SecondaryAlertBodyFieldFromJson(
    Map<String, dynamic> json) {
  return _SecondaryAlertBodyField.fromJson(json);
}

/// @nodoc
mixin _$SecondaryAlertBodyField {
  String get type => throw _privateConstructorUsedError;
  String get label => throw _privateConstructorUsedError;
  String? get format => throw _privateConstructorUsedError;
  String get fieldName => throw _privateConstructorUsedError;
  bool get mandatory => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $SecondaryAlertBodyFieldCopyWith<SecondaryAlertBodyField> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SecondaryAlertBodyFieldCopyWith<$Res> {
  factory $SecondaryAlertBodyFieldCopyWith(SecondaryAlertBodyField value,
          $Res Function(SecondaryAlertBodyField) then) =
      _$SecondaryAlertBodyFieldCopyWithImpl<$Res, SecondaryAlertBodyField>;
  @useResult
  $Res call(
      {String type,
      String label,
      String? format,
      String fieldName,
      bool mandatory});
}

/// @nodoc
class _$SecondaryAlertBodyFieldCopyWithImpl<$Res,
        $Val extends SecondaryAlertBodyField>
    implements $SecondaryAlertBodyFieldCopyWith<$Res> {
  _$SecondaryAlertBodyFieldCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? type = null,
    Object? label = null,
    Object? format = freezed,
    Object? fieldName = null,
    Object? mandatory = null,
  }) {
    return _then(_value.copyWith(
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      label: null == label
          ? _value.label
          : label // ignore: cast_nullable_to_non_nullable
              as String,
      format: freezed == format
          ? _value.format
          : format // ignore: cast_nullable_to_non_nullable
              as String?,
      fieldName: null == fieldName
          ? _value.fieldName
          : fieldName // ignore: cast_nullable_to_non_nullable
              as String,
      mandatory: null == mandatory
          ? _value.mandatory
          : mandatory // ignore: cast_nullable_to_non_nullable
              as bool,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$SecondaryAlertBodyFieldImplCopyWith<$Res>
    implements $SecondaryAlertBodyFieldCopyWith<$Res> {
  factory _$$SecondaryAlertBodyFieldImplCopyWith(
          _$SecondaryAlertBodyFieldImpl value,
          $Res Function(_$SecondaryAlertBodyFieldImpl) then) =
      __$$SecondaryAlertBodyFieldImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String type,
      String label,
      String? format,
      String fieldName,
      bool mandatory});
}

/// @nodoc
class __$$SecondaryAlertBodyFieldImplCopyWithImpl<$Res>
    extends _$SecondaryAlertBodyFieldCopyWithImpl<$Res,
        _$SecondaryAlertBodyFieldImpl>
    implements _$$SecondaryAlertBodyFieldImplCopyWith<$Res> {
  __$$SecondaryAlertBodyFieldImplCopyWithImpl(
      _$SecondaryAlertBodyFieldImpl _value,
      $Res Function(_$SecondaryAlertBodyFieldImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? type = null,
    Object? label = null,
    Object? format = freezed,
    Object? fieldName = null,
    Object? mandatory = null,
  }) {
    return _then(_$SecondaryAlertBodyFieldImpl(
      type: null == type
          ? _value.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      label: null == label
          ? _value.label
          : label // ignore: cast_nullable_to_non_nullable
              as String,
      format: freezed == format
          ? _value.format
          : format // ignore: cast_nullable_to_non_nullable
              as String?,
      fieldName: null == fieldName
          ? _value.fieldName
          : fieldName // ignore: cast_nullable_to_non_nullable
              as String,
      mandatory: null == mandatory
          ? _value.mandatory
          : mandatory // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$SecondaryAlertBodyFieldImpl implements _SecondaryAlertBodyField {
  const _$SecondaryAlertBodyFieldImpl(
      {required this.type,
      required this.label,
      this.format,
      required this.fieldName,
      this.mandatory = false});

  factory _$SecondaryAlertBodyFieldImpl.fromJson(Map<String, dynamic> json) =>
      _$$SecondaryAlertBodyFieldImplFromJson(json);

  @override
  final String type;
  @override
  final String label;
  @override
  final String? format;
  @override
  final String fieldName;
  @override
  @JsonKey()
  final bool mandatory;

  @override
  String toString() {
    return 'SecondaryAlertBodyField(type: $type, label: $label, format: $format, fieldName: $fieldName, mandatory: $mandatory)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SecondaryAlertBodyFieldImpl &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.format, format) || other.format == format) &&
            (identical(other.fieldName, fieldName) ||
                other.fieldName == fieldName) &&
            (identical(other.mandatory, mandatory) ||
                other.mandatory == mandatory));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode =>
      Object.hash(runtimeType, type, label, format, fieldName, mandatory);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$SecondaryAlertBodyFieldImplCopyWith<_$SecondaryAlertBodyFieldImpl>
      get copyWith => __$$SecondaryAlertBodyFieldImplCopyWithImpl<
          _$SecondaryAlertBodyFieldImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SecondaryAlertBodyFieldImplToJson(
      this,
    );
  }
}

abstract class _SecondaryAlertBodyField implements SecondaryAlertBodyField {
  const factory _SecondaryAlertBodyField(
      {required final String type,
      required final String label,
      final String? format,
      required final String fieldName,
      final bool mandatory}) = _$SecondaryAlertBodyFieldImpl;

  factory _SecondaryAlertBodyField.fromJson(Map<String, dynamic> json) =
      _$SecondaryAlertBodyFieldImpl.fromJson;

  @override
  String get type;
  @override
  String get label;
  @override
  String? get format;
  @override
  String get fieldName;
  @override
  bool get mandatory;
  @override
  @JsonKey(ignore: true)
  _$$SecondaryAlertBodyFieldImplCopyWith<_$SecondaryAlertBodyFieldImpl>
      get copyWith => throw _privateConstructorUsedError;
}

AlertCondition _$AlertConditionFromJson(Map<String, dynamic> json) {
  return _AlertCondition.fromJson(json);
}

/// @nodoc
mixin _$AlertCondition {
  String get expression =>
      throw _privateConstructorUsedError; // e.g., condition or "DEFAULT"
  String get value =>
      throw _privateConstructorUsedError; // e.g., "To Administer"
  String? get title => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $AlertConditionCopyWith<AlertCondition> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AlertConditionCopyWith<$Res> {
  factory $AlertConditionCopyWith(
          AlertCondition value, $Res Function(AlertCondition) then) =
      _$AlertConditionCopyWithImpl<$Res, AlertCondition>;
  @useResult
  $Res call(
      {String expression, String value, String? title, String? description});
}

/// @nodoc
class _$AlertConditionCopyWithImpl<$Res, $Val extends AlertCondition>
    implements $AlertConditionCopyWith<$Res> {
  _$AlertConditionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? expression = null,
    Object? value = null,
    Object? title = freezed,
    Object? description = freezed,
  }) {
    return _then(_value.copyWith(
      expression: null == expression
          ? _value.expression
          : expression // ignore: cast_nullable_to_non_nullable
              as String,
      value: null == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as String,
      title: freezed == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String?,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$AlertConditionImplCopyWith<$Res>
    implements $AlertConditionCopyWith<$Res> {
  factory _$$AlertConditionImplCopyWith(_$AlertConditionImpl value,
          $Res Function(_$AlertConditionImpl) then) =
      __$$AlertConditionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String expression, String value, String? title, String? description});
}

/// @nodoc
class __$$AlertConditionImplCopyWithImpl<$Res>
    extends _$AlertConditionCopyWithImpl<$Res, _$AlertConditionImpl>
    implements _$$AlertConditionImplCopyWith<$Res> {
  __$$AlertConditionImplCopyWithImpl(
      _$AlertConditionImpl _value, $Res Function(_$AlertConditionImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? expression = null,
    Object? value = null,
    Object? title = freezed,
    Object? description = freezed,
  }) {
    return _then(_$AlertConditionImpl(
      expression: null == expression
          ? _value.expression
          : expression // ignore: cast_nullable_to_non_nullable
              as String,
      value: null == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as String,
      title: freezed == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String?,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$AlertConditionImpl implements _AlertCondition {
  const _$AlertConditionImpl(
      {required this.expression,
      required this.value,
      this.title,
      this.description});

  factory _$AlertConditionImpl.fromJson(Map<String, dynamic> json) =>
      _$$AlertConditionImplFromJson(json);

  @override
  final String expression;
// e.g., condition or "DEFAULT"
  @override
  final String value;
// e.g., "To Administer"
  @override
  final String? title;
  @override
  final String? description;

  @override
  String toString() {
    return 'AlertCondition(expression: $expression, value: $value, title: $title, description: $description)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AlertConditionImpl &&
            (identical(other.expression, expression) ||
                other.expression == expression) &&
            (identical(other.value, value) || other.value == value) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode =>
      Object.hash(runtimeType, expression, value, title, description);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$AlertConditionImplCopyWith<_$AlertConditionImpl> get copyWith =>
      __$$AlertConditionImplCopyWithImpl<_$AlertConditionImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$AlertConditionImplToJson(
      this,
    );
  }
}

abstract class _AlertCondition implements AlertCondition {
  const factory _AlertCondition(
      {required final String expression,
      required final String value,
      final String? title,
      final String? description}) = _$AlertConditionImpl;

  factory _AlertCondition.fromJson(Map<String, dynamic> json) =
      _$AlertConditionImpl.fromJson;

  @override
  String get expression;
  @override // e.g., condition or "DEFAULT"
  String get value;
  @override // e.g., "To Administer"
  String? get title;
  @override
  String? get description;
  @override
  @JsonKey(ignore: true)
  _$$AlertConditionImplCopyWith<_$AlertConditionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

MultiEntityConfig _$MultiEntityConfigFromJson(Map<String, dynamic> json) {
  return _MultiEntityConfig.fromJson(json);
}

/// @nodoc
mixin _$MultiEntityConfig {
  String get sourcePageKey =>
      throw _privateConstructorUsedError; // Page containing the multi-select field
  String get sourceFieldKey => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $MultiEntityConfigCopyWith<MultiEntityConfig> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MultiEntityConfigCopyWith<$Res> {
  factory $MultiEntityConfigCopyWith(
          MultiEntityConfig value, $Res Function(MultiEntityConfig) then) =
      _$MultiEntityConfigCopyWithImpl<$Res, MultiEntityConfig>;
  @useResult
  $Res call({String sourcePageKey, String sourceFieldKey});
}

/// @nodoc
class _$MultiEntityConfigCopyWithImpl<$Res, $Val extends MultiEntityConfig>
    implements $MultiEntityConfigCopyWith<$Res> {
  _$MultiEntityConfigCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sourcePageKey = null,
    Object? sourceFieldKey = null,
  }) {
    return _then(_value.copyWith(
      sourcePageKey: null == sourcePageKey
          ? _value.sourcePageKey
          : sourcePageKey // ignore: cast_nullable_to_non_nullable
              as String,
      sourceFieldKey: null == sourceFieldKey
          ? _value.sourceFieldKey
          : sourceFieldKey // ignore: cast_nullable_to_non_nullable
              as String,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MultiEntityConfigImplCopyWith<$Res>
    implements $MultiEntityConfigCopyWith<$Res> {
  factory _$$MultiEntityConfigImplCopyWith(_$MultiEntityConfigImpl value,
          $Res Function(_$MultiEntityConfigImpl) then) =
      __$$MultiEntityConfigImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String sourcePageKey, String sourceFieldKey});
}

/// @nodoc
class __$$MultiEntityConfigImplCopyWithImpl<$Res>
    extends _$MultiEntityConfigCopyWithImpl<$Res, _$MultiEntityConfigImpl>
    implements _$$MultiEntityConfigImplCopyWith<$Res> {
  __$$MultiEntityConfigImplCopyWithImpl(_$MultiEntityConfigImpl _value,
      $Res Function(_$MultiEntityConfigImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sourcePageKey = null,
    Object? sourceFieldKey = null,
  }) {
    return _then(_$MultiEntityConfigImpl(
      sourcePageKey: null == sourcePageKey
          ? _value.sourcePageKey
          : sourcePageKey // ignore: cast_nullable_to_non_nullable
              as String,
      sourceFieldKey: null == sourceFieldKey
          ? _value.sourceFieldKey
          : sourceFieldKey // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$MultiEntityConfigImpl implements _MultiEntityConfig {
  const _$MultiEntityConfigImpl(
      {required this.sourcePageKey, required this.sourceFieldKey});

  factory _$MultiEntityConfigImpl.fromJson(Map<String, dynamic> json) =>
      _$$MultiEntityConfigImplFromJson(json);

  @override
  final String sourcePageKey;
// Page containing the multi-select field
  @override
  final String sourceFieldKey;

  @override
  String toString() {
    return 'MultiEntityConfig(sourcePageKey: $sourcePageKey, sourceFieldKey: $sourceFieldKey)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MultiEntityConfigImpl &&
            (identical(other.sourcePageKey, sourcePageKey) ||
                other.sourcePageKey == sourcePageKey) &&
            (identical(other.sourceFieldKey, sourceFieldKey) ||
                other.sourceFieldKey == sourceFieldKey));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, sourcePageKey, sourceFieldKey);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$MultiEntityConfigImplCopyWith<_$MultiEntityConfigImpl> get copyWith =>
      __$$MultiEntityConfigImplCopyWithImpl<_$MultiEntityConfigImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MultiEntityConfigImplToJson(
      this,
    );
  }
}

abstract class _MultiEntityConfig implements MultiEntityConfig {
  const factory _MultiEntityConfig(
      {required final String sourcePageKey,
      required final String sourceFieldKey}) = _$MultiEntityConfigImpl;

  factory _MultiEntityConfig.fromJson(Map<String, dynamic> json) =
      _$MultiEntityConfigImpl.fromJson;

  @override
  String get sourcePageKey;
  @override // Page containing the multi-select field
  String get sourceFieldKey;
  @override
  @JsonKey(ignore: true)
  _$$MultiEntityConfigImplCopyWith<_$MultiEntityConfigImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ComparisonConfig _$ComparisonConfigFromJson(Map<String, dynamic> json) {
  return _ComparisonConfig.fromJson(json);
}

/// @nodoc
mixin _$ComparisonConfig {
  String get model =>
      throw _privateConstructorUsedError; // table to search (e.g., "stock", "projectBeneficiary")
  String get extractKey =>
      throw _privateConstructorUsedError; // field to match scanned value against
  String get extractFrom =>
      throw _privateConstructorUsedError; // "additionalFields" or "column"
  List<ComparisonFilter> get filters => throw _privateConstructorUsedError;
  String? get errorMessage => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ComparisonConfigCopyWith<ComparisonConfig> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ComparisonConfigCopyWith<$Res> {
  factory $ComparisonConfigCopyWith(
          ComparisonConfig value, $Res Function(ComparisonConfig) then) =
      _$ComparisonConfigCopyWithImpl<$Res, ComparisonConfig>;
  @useResult
  $Res call(
      {String model,
      String extractKey,
      String extractFrom,
      List<ComparisonFilter> filters,
      String? errorMessage});
}

/// @nodoc
class _$ComparisonConfigCopyWithImpl<$Res, $Val extends ComparisonConfig>
    implements $ComparisonConfigCopyWith<$Res> {
  _$ComparisonConfigCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? model = null,
    Object? extractKey = null,
    Object? extractFrom = null,
    Object? filters = null,
    Object? errorMessage = freezed,
  }) {
    return _then(_value.copyWith(
      model: null == model
          ? _value.model
          : model // ignore: cast_nullable_to_non_nullable
              as String,
      extractKey: null == extractKey
          ? _value.extractKey
          : extractKey // ignore: cast_nullable_to_non_nullable
              as String,
      extractFrom: null == extractFrom
          ? _value.extractFrom
          : extractFrom // ignore: cast_nullable_to_non_nullable
              as String,
      filters: null == filters
          ? _value.filters
          : filters // ignore: cast_nullable_to_non_nullable
              as List<ComparisonFilter>,
      errorMessage: freezed == errorMessage
          ? _value.errorMessage
          : errorMessage // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ComparisonConfigImplCopyWith<$Res>
    implements $ComparisonConfigCopyWith<$Res> {
  factory _$$ComparisonConfigImplCopyWith(_$ComparisonConfigImpl value,
          $Res Function(_$ComparisonConfigImpl) then) =
      __$$ComparisonConfigImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String model,
      String extractKey,
      String extractFrom,
      List<ComparisonFilter> filters,
      String? errorMessage});
}

/// @nodoc
class __$$ComparisonConfigImplCopyWithImpl<$Res>
    extends _$ComparisonConfigCopyWithImpl<$Res, _$ComparisonConfigImpl>
    implements _$$ComparisonConfigImplCopyWith<$Res> {
  __$$ComparisonConfigImplCopyWithImpl(_$ComparisonConfigImpl _value,
      $Res Function(_$ComparisonConfigImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? model = null,
    Object? extractKey = null,
    Object? extractFrom = null,
    Object? filters = null,
    Object? errorMessage = freezed,
  }) {
    return _then(_$ComparisonConfigImpl(
      model: null == model
          ? _value.model
          : model // ignore: cast_nullable_to_non_nullable
              as String,
      extractKey: null == extractKey
          ? _value.extractKey
          : extractKey // ignore: cast_nullable_to_non_nullable
              as String,
      extractFrom: null == extractFrom
          ? _value.extractFrom
          : extractFrom // ignore: cast_nullable_to_non_nullable
              as String,
      filters: null == filters
          ? _value._filters
          : filters // ignore: cast_nullable_to_non_nullable
              as List<ComparisonFilter>,
      errorMessage: freezed == errorMessage
          ? _value.errorMessage
          : errorMessage // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true, includeIfNull: false)
class _$ComparisonConfigImpl implements _ComparisonConfig {
  const _$ComparisonConfigImpl(
      {required this.model,
      required this.extractKey,
      this.extractFrom = 'additionalFields',
      final List<ComparisonFilter> filters = const [],
      this.errorMessage})
      : _filters = filters;

  factory _$ComparisonConfigImpl.fromJson(Map<String, dynamic> json) =>
      _$$ComparisonConfigImplFromJson(json);

  @override
  final String model;
// table to search (e.g., "stock", "projectBeneficiary")
  @override
  final String extractKey;
// field to match scanned value against
  @override
  @JsonKey()
  final String extractFrom;
// "additionalFields" or "column"
  final List<ComparisonFilter> _filters;
// "additionalFields" or "column"
  @override
  @JsonKey()
  List<ComparisonFilter> get filters {
    if (_filters is EqualUnmodifiableListView) return _filters;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_filters);
  }

  @override
  final String? errorMessage;

  @override
  String toString() {
    return 'ComparisonConfig(model: $model, extractKey: $extractKey, extractFrom: $extractFrom, filters: $filters, errorMessage: $errorMessage)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ComparisonConfigImpl &&
            (identical(other.model, model) || other.model == model) &&
            (identical(other.extractKey, extractKey) ||
                other.extractKey == extractKey) &&
            (identical(other.extractFrom, extractFrom) ||
                other.extractFrom == extractFrom) &&
            const DeepCollectionEquality().equals(other._filters, _filters) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, model, extractKey, extractFrom,
      const DeepCollectionEquality().hash(_filters), errorMessage);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ComparisonConfigImplCopyWith<_$ComparisonConfigImpl> get copyWith =>
      __$$ComparisonConfigImplCopyWithImpl<_$ComparisonConfigImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ComparisonConfigImplToJson(
      this,
    );
  }
}

abstract class _ComparisonConfig implements ComparisonConfig {
  const factory _ComparisonConfig(
      {required final String model,
      required final String extractKey,
      final String extractFrom,
      final List<ComparisonFilter> filters,
      final String? errorMessage}) = _$ComparisonConfigImpl;

  factory _ComparisonConfig.fromJson(Map<String, dynamic> json) =
      _$ComparisonConfigImpl.fromJson;

  @override
  String get model;
  @override // table to search (e.g., "stock", "projectBeneficiary")
  String get extractKey;
  @override // field to match scanned value against
  String get extractFrom;
  @override // "additionalFields" or "column"
  List<ComparisonFilter> get filters;
  @override
  String? get errorMessage;
  @override
  @JsonKey(ignore: true)
  _$$ComparisonConfigImplCopyWith<_$ComparisonConfigImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

LabelPlaceHolder _$LabelPlaceHolderFromJson(Map<String, dynamic> json) {
  return _LabelPlaceHolder.fromJson(json);
}

/// @nodoc
mixin _$LabelPlaceHolder {
  String get key => throw _privateConstructorUsedError;
  String get value => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $LabelPlaceHolderCopyWith<LabelPlaceHolder> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $LabelPlaceHolderCopyWith<$Res> {
  factory $LabelPlaceHolderCopyWith(
          LabelPlaceHolder value, $Res Function(LabelPlaceHolder) then) =
      _$LabelPlaceHolderCopyWithImpl<$Res, LabelPlaceHolder>;
  @useResult
  $Res call({String key, String value});
}

/// @nodoc
class _$LabelPlaceHolderCopyWithImpl<$Res, $Val extends LabelPlaceHolder>
    implements $LabelPlaceHolderCopyWith<$Res> {
  _$LabelPlaceHolderCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? value = null,
  }) {
    return _then(_value.copyWith(
      key: null == key
          ? _value.key
          : key // ignore: cast_nullable_to_non_nullable
              as String,
      value: null == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as String,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$LabelPlaceHolderImplCopyWith<$Res>
    implements $LabelPlaceHolderCopyWith<$Res> {
  factory _$$LabelPlaceHolderImplCopyWith(_$LabelPlaceHolderImpl value,
          $Res Function(_$LabelPlaceHolderImpl) then) =
      __$$LabelPlaceHolderImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String key, String value});
}

/// @nodoc
class __$$LabelPlaceHolderImplCopyWithImpl<$Res>
    extends _$LabelPlaceHolderCopyWithImpl<$Res, _$LabelPlaceHolderImpl>
    implements _$$LabelPlaceHolderImplCopyWith<$Res> {
  __$$LabelPlaceHolderImplCopyWithImpl(_$LabelPlaceHolderImpl _value,
      $Res Function(_$LabelPlaceHolderImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? value = null,
  }) {
    return _then(_$LabelPlaceHolderImpl(
      key: null == key
          ? _value.key
          : key // ignore: cast_nullable_to_non_nullable
              as String,
      value: null == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$LabelPlaceHolderImpl implements _LabelPlaceHolder {
  const _$LabelPlaceHolderImpl({required this.key, required this.value});

  factory _$LabelPlaceHolderImpl.fromJson(Map<String, dynamic> json) =>
      _$$LabelPlaceHolderImplFromJson(json);

  @override
  final String key;
  @override
  final String value;

  @override
  String toString() {
    return 'LabelPlaceHolder(key: $key, value: $value)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$LabelPlaceHolderImpl &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.value, value) || other.value == value));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, key, value);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$LabelPlaceHolderImplCopyWith<_$LabelPlaceHolderImpl> get copyWith =>
      __$$LabelPlaceHolderImplCopyWithImpl<_$LabelPlaceHolderImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$LabelPlaceHolderImplToJson(
      this,
    );
  }
}

abstract class _LabelPlaceHolder implements LabelPlaceHolder {
  const factory _LabelPlaceHolder(
      {required final String key,
      required final String value}) = _$LabelPlaceHolderImpl;

  factory _LabelPlaceHolder.fromJson(Map<String, dynamic> json) =
      _$LabelPlaceHolderImpl.fromJson;

  @override
  String get key;
  @override
  String get value;
  @override
  @JsonKey(ignore: true)
  _$$LabelPlaceHolderImplCopyWith<_$LabelPlaceHolderImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ComparisonFilter _$ComparisonFilterFromJson(Map<String, dynamic> json) {
  return _ComparisonFilter.fromJson(json);
}

/// @nodoc
mixin _$ComparisonFilter {
  String get key =>
      throw _privateConstructorUsedError; // DB column name (e.g., "senderId")
  String get value =>
      throw _privateConstructorUsedError; // default template (e.g., "{{navigation.facilityFromWhich}}")
  String get operation => throw _privateConstructorUsedError;
  String? get switchOn =>
      throw _privateConstructorUsedError; // template for conditional switch (e.g., "{{navigation.stockEntryType}}")
  Map<String, String>? get cases => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ComparisonFilterCopyWith<ComparisonFilter> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ComparisonFilterCopyWith<$Res> {
  factory $ComparisonFilterCopyWith(
          ComparisonFilter value, $Res Function(ComparisonFilter) then) =
      _$ComparisonFilterCopyWithImpl<$Res, ComparisonFilter>;
  @useResult
  $Res call(
      {String key,
      String value,
      String operation,
      String? switchOn,
      Map<String, String>? cases});
}

/// @nodoc
class _$ComparisonFilterCopyWithImpl<$Res, $Val extends ComparisonFilter>
    implements $ComparisonFilterCopyWith<$Res> {
  _$ComparisonFilterCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? value = null,
    Object? operation = null,
    Object? switchOn = freezed,
    Object? cases = freezed,
  }) {
    return _then(_value.copyWith(
      key: null == key
          ? _value.key
          : key // ignore: cast_nullable_to_non_nullable
              as String,
      value: null == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as String,
      operation: null == operation
          ? _value.operation
          : operation // ignore: cast_nullable_to_non_nullable
              as String,
      switchOn: freezed == switchOn
          ? _value.switchOn
          : switchOn // ignore: cast_nullable_to_non_nullable
              as String?,
      cases: freezed == cases
          ? _value.cases
          : cases // ignore: cast_nullable_to_non_nullable
              as Map<String, String>?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ComparisonFilterImplCopyWith<$Res>
    implements $ComparisonFilterCopyWith<$Res> {
  factory _$$ComparisonFilterImplCopyWith(_$ComparisonFilterImpl value,
          $Res Function(_$ComparisonFilterImpl) then) =
      __$$ComparisonFilterImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String key,
      String value,
      String operation,
      String? switchOn,
      Map<String, String>? cases});
}

/// @nodoc
class __$$ComparisonFilterImplCopyWithImpl<$Res>
    extends _$ComparisonFilterCopyWithImpl<$Res, _$ComparisonFilterImpl>
    implements _$$ComparisonFilterImplCopyWith<$Res> {
  __$$ComparisonFilterImplCopyWithImpl(_$ComparisonFilterImpl _value,
      $Res Function(_$ComparisonFilterImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? value = null,
    Object? operation = null,
    Object? switchOn = freezed,
    Object? cases = freezed,
  }) {
    return _then(_$ComparisonFilterImpl(
      key: null == key
          ? _value.key
          : key // ignore: cast_nullable_to_non_nullable
              as String,
      value: null == value
          ? _value.value
          : value // ignore: cast_nullable_to_non_nullable
              as String,
      operation: null == operation
          ? _value.operation
          : operation // ignore: cast_nullable_to_non_nullable
              as String,
      switchOn: freezed == switchOn
          ? _value.switchOn
          : switchOn // ignore: cast_nullable_to_non_nullable
              as String?,
      cases: freezed == cases
          ? _value._cases
          : cases // ignore: cast_nullable_to_non_nullable
              as Map<String, String>?,
    ));
  }
}

/// @nodoc

@JsonSerializable(explicitToJson: true, includeIfNull: false)
class _$ComparisonFilterImpl implements _ComparisonFilter {
  const _$ComparisonFilterImpl(
      {required this.key,
      required this.value,
      this.operation = 'equals',
      this.switchOn,
      final Map<String, String>? cases})
      : _cases = cases;

  factory _$ComparisonFilterImpl.fromJson(Map<String, dynamic> json) =>
      _$$ComparisonFilterImplFromJson(json);

  @override
  final String key;
// DB column name (e.g., "senderId")
  @override
  final String value;
// default template (e.g., "{{navigation.facilityFromWhich}}")
  @override
  @JsonKey()
  final String operation;
  @override
  final String? switchOn;
// template for conditional switch (e.g., "{{navigation.stockEntryType}}")
  final Map<String, String>? _cases;
// template for conditional switch (e.g., "{{navigation.stockEntryType}}")
  @override
  Map<String, String>? get cases {
    final value = _cases;
    if (value == null) return null;
    if (_cases is EqualUnmodifiableMapView) return _cases;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  String toString() {
    return 'ComparisonFilter(key: $key, value: $value, operation: $operation, switchOn: $switchOn, cases: $cases)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ComparisonFilterImpl &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.value, value) || other.value == value) &&
            (identical(other.operation, operation) ||
                other.operation == operation) &&
            (identical(other.switchOn, switchOn) ||
                other.switchOn == switchOn) &&
            const DeepCollectionEquality().equals(other._cases, _cases));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, key, value, operation, switchOn,
      const DeepCollectionEquality().hash(_cases));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ComparisonFilterImplCopyWith<_$ComparisonFilterImpl> get copyWith =>
      __$$ComparisonFilterImplCopyWithImpl<_$ComparisonFilterImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ComparisonFilterImplToJson(
      this,
    );
  }
}

abstract class _ComparisonFilter implements ComparisonFilter {
  const factory _ComparisonFilter(
      {required final String key,
      required final String value,
      final String operation,
      final String? switchOn,
      final Map<String, String>? cases}) = _$ComparisonFilterImpl;

  factory _ComparisonFilter.fromJson(Map<String, dynamic> json) =
      _$ComparisonFilterImpl.fromJson;

  @override
  String get key;
  @override // DB column name (e.g., "senderId")
  String get value;
  @override // default template (e.g., "{{navigation.facilityFromWhich}}")
  String get operation;
  @override
  String? get switchOn;
  @override // template for conditional switch (e.g., "{{navigation.stockEntryType}}")
  Map<String, String>? get cases;
  @override
  @JsonKey(ignore: true)
  _$$ComparisonFilterImplCopyWith<_$ComparisonFilterImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
