// create a singleton class for RegistrationDelivery package where set data and get data methods are defined

import 'dart:convert';

import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/hf_referral.dart';
import 'package:digit_data_model/models/entities/user_action.dart';
import 'package:digit_data_model/models/templates/template_config.dart';
import 'package:digit_flow_builder/utils/interpolation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../debug/flow_debugger.dart';
import '../debug/resolver_suggester.dart';
import 'function_registry.dart';

class FlowBuilderSingleton {
  static final FlowBuilderSingleton _singleton =
      FlowBuilderSingleton._internal();

  factory FlowBuilderSingleton() {
    return _singleton;
  }

  FlowBuilderSingleton._internal();

  String? _tenantId;
  String? _loggedInUserUuid;
  UserModel? _loggedInUser;
  double? _maxRadius;
  String? _projectId;
  BeneficiaryType? _beneficiaryType;
  ProjectTypeModel? _projectType;
  ProjectModel? _selectedProject;
  // Untouched copies of the campaign-scoped models used as the source of
  // truth when the active delivery method changes and we need to re-derive
  // the filtered [_projectType] / [_selectedProject] from scratch.
  ProjectTypeModel? _rawProjectType;
  ProjectModel? _rawSelectedProject;
  BoundaryModel? _boundaryModel;
  PersistenceConfiguration? _persistenceConfiguration = PersistenceConfiguration
      .offlineFirst; // Default to offline first persistence configuration
  Map<String, TemplateConfig>? _templateConfigs;
  List<Map<String, dynamic>>?
      _userRoles; // User roles from app level (e.g., [{"code": "WAREHOUSE_MANAGER", "name": "Warehouse Manager"}])
  int? _beneficiaryIdMinCount;
  String? _activeDeliveryMethod;

  void setBoundary({required BoundaryModel boundary}) {
    _boundaryModel = boundary;
    // A parent set for an earlier boundary must not outlive it; callers that
    // know the parent set it after this.
    _parentBoundaryModel = null;
  }

  BoundaryModel? _parentBoundaryModel;

  /// Parent of [boundary], when the host app can resolve it (null at the
  /// top level). Used for records kept one level above the selection.
  void setParentBoundary({BoundaryModel? boundary}) {
    _parentBoundaryModel = boundary;
  }

  void setPersistenceConfiguration(
      {required PersistenceConfiguration persistenceConfiguration}) {
    _persistenceConfiguration = persistenceConfiguration;
  }

  void setInitialData({
    required String loggedInUserUuid,
    required double maxRadius,
    required String projectId,
    required BeneficiaryType selectedBeneficiaryType,
    required ProjectTypeModel? projectType,
    required ProjectModel selectedProject,
    required UserModel? loggedInUser,
    List<Map<String, dynamic>>? userRoles,
    int? beneficiaryIdMinCount,
  }) {
    _loggedInUserUuid = loggedInUserUuid;
    _maxRadius = maxRadius;
    _projectId = projectId;
    _beneficiaryType = selectedBeneficiaryType;
    // Store raw as the source of truth. The delivery-method filter is only
    // applied later, at module tap, by [setActiveDeliveryMethod] — the schema
    // isn't known at project-selection time. Clearing the stale method here
    // prevents a prior module's filter from carrying over across project
    // re-selects.
    _rawProjectType = projectType;
    _rawSelectedProject = selectedProject;
    _activeDeliveryMethod = null;
    _projectType = projectType;
    _selectedProject = selectedProject;
    _loggedInUser = loggedInUser;
    _userRoles = userRoles;
    _beneficiaryIdMinCount = beneficiaryIdMinCount;
  }

  void setUserRoles(List<Map<String, dynamic>>? userRoles) {
    _userRoles = userRoles;
  }

  void setTenantId(String tenantId) {
    _tenantId = tenantId;
  }

  // Seed just the projectId. Background isolates don't call setInitialData
  // (they have no user session), but sync mappers still key requests off
  // projectId — so the app entrypoint rehydrates it from persistent storage.
  void setProjectId(String projectId) {
    _projectId = projectId;
  }

  void setTemplateConfigs(Map<String, TemplateConfig> templateConfigs) {
    _templateConfigs = templateConfigs;
  }

  // Active delivery method for the module the user is currently inside
  // (CLF / TRANSITPOST / HOUSEHOLDSTRATEGY for polio, or the module schemaKey
  // otherwise). Setting this re-derives [_projectType] / [_selectedProject]
  // from their untouched raw copies so a single cycle with multiple
  // method-specific deliveries is scoped per flow — all downstream reads
  // (registry helpers, wrapper builder, direct singleton access) see the
  // same filtered view.
  void setActiveDeliveryMethod(String? method) {
    _activeDeliveryMethod = method;
    _projectType = _filterProjectTypeByActiveMethod(_rawProjectType);
    _selectedProject = _filterProjectByActiveMethod(_rawSelectedProject);
  }

  /// Returns [pt] with each cycle's `deliveries` narrowed to the active
  /// delivery method. Returns the input unchanged when no method is active,
  /// or when the campaign predates method-tagged deliveries (any cycle where
  /// no delivery carries `deliveryMethod` is left as-is).
  ProjectTypeModel? _filterProjectTypeByActiveMethod(ProjectTypeModel? pt) {
    if (pt == null) return pt;
    final method = _activeDeliveryMethod;
    if (method == null || method.isEmpty) return pt;
    final cycles = pt.cycles;
    if (cycles == null || cycles.isEmpty) return pt;
    final filteredCycles = cycles.map((cycle) {
      final deliveries = cycle.deliveries;
      if (deliveries == null || deliveries.isEmpty) return cycle;
      final anyTagged = deliveries.any((d) => d.deliveryMethod != null);
      if (!anyTagged) return cycle;
      return cycle.copyWith(
        deliveries:
            deliveries.where((d) => d.deliveryMethod == method).toList(),
      );
    }).toList();
    return pt.copyWith(cycles: filteredCycles);
  }

  /// Returns [project] with `additionalDetails.projectType` filtered by the
  /// active delivery method. Copy chain preserves untouched siblings.
  ProjectModel? _filterProjectByActiveMethod(ProjectModel? project) {
    if (project == null) return project;
    final method = _activeDeliveryMethod;
    if (method == null || method.isEmpty) return project;
    final ad = project.additionalDetails;
    if (ad == null) return project;
    final filteredPt = _filterProjectTypeByActiveMethod(ad.projectType);
    if (identical(filteredPt, ad.projectType)) return project;
    return project.copyWith(
      additionalDetails: ad.copyWith(projectType: filteredPt),
    );
  }

  String? get tenantId => _tenantId;

  String? get loggedInUserUuid => _loggedInUserUuid;

  double? get maxRadius => _maxRadius;

  String? get projectId => _projectId;

  BeneficiaryType? get beneficiaryType => _beneficiaryType;

  ProjectTypeModel? get projectType => _projectType;

  ProjectModel? get selectedProject => _selectedProject;

  BoundaryModel? get boundary => _boundaryModel;

  BoundaryModel? get parentBoundary => _parentBoundaryModel;

  PersistenceConfiguration? get persistenceConfiguration =>
      _persistenceConfiguration;

  UserModel? get loggedInUser => _loggedInUser;

  Map<String, TemplateConfig>? get templateConfigs => _templateConfigs;

  List<Map<String, dynamic>>? get userRoles => _userRoles;

  int? get beneficiaryIdMinCount => _beneficiaryIdMinCount;

  String? get activeDeliveryMethod => _activeDeliveryMethod;

  /// Whether the current project's cycles contain any delivery tagged with
  /// [method]. Reads from the untouched [_rawProjectType] so the answer
  /// doesn't shrink when [setActiveDeliveryMethod] has filtered the visible
  /// view.
  ///
  /// Legacy-safe: when no cycle carries a `deliveryMethod` at all (older
  /// configs that predate method tagging), returns true — callers use this
  /// to decide whether to hide a home card, and "no tags" should not hide
  /// anything.
  bool hasDeliveryMethod(String method) {
    final cycles = _rawProjectType?.cycles;
    if (cycles == null || cycles.isEmpty) return true;
    final anyTagged = cycles.any((c) =>
        (c.deliveries ?? const []).any((d) => d.deliveryMethod != null));
    if (!anyTagged) return true;
    return cycles.any((c) =>
        (c.deliveries ?? const []).any((d) => d.deliveryMethod == method));
  }
}

/// TODO: WILL REMOVE THIS FUNCTION ALSO : TEMPORARY
Map<String, dynamic> transformJson(Map<String, dynamic> inputJson) {
  try {
    final transformed = <String, dynamic>{
      'name': inputJson['name'],
      'version': inputJson['version'],
      'pages': <String, dynamic>{},
      'summary': inputJson['summary'],
      'templates': <String, dynamic>{},
    };

    for (final page in inputJson['pages'] as List<dynamic>) {
      final pageMap = page as Map<String, dynamic>;
      final pageKey = pageMap['page'];
      final type = pageMap['type'];

      final Map<String, dynamic> properties = {};

      for (final prop in pageMap['properties'] as List<dynamic>) {
        final property = prop as Map<String, dynamic>;
        final fieldName = property['fieldName'];
        if (fieldName != null) {
          properties[fieldName] = Map<String, dynamic>.from(property);
        }
      }

      final transformedPage = <String, dynamic>{
        'label': pageMap['label'],
        'order': pageMap['order'],
        'type': pageMap['type'],
        'format': pageMap['format'],
        'description': pageMap['description'],
        'labelPlaceHolders': pageMap['labelPlaceHolders'],
        'descriptionPlaceHolders': pageMap['descriptionPlaceHolders'],
        'actionLabel': pageMap['actionLabel'],
        'properties': properties,
        'value': pageMap['value'],
        'required': pageMap['required'],
        'hidden': pageMap['hidden'],
        'helpText': pageMap['helpText'],
        'innerLabel': pageMap['innerLabel'],
        'validations': pageMap['validations'],
        'tooltip': pageMap['tooltip'],
        'startDate': pageMap['startDate'],
        'endDate': pageMap['endDate'],
        'readOnly': pageMap['readOnly'],
        'charCount': pageMap['charCount'],
        'systemDate': pageMap['systemDate'],
        'isMultiSelect': pageMap['isMultiSelect'],
        'includeInForm': pageMap['includeInForm'],
        'includeInSummary': pageMap['includeInSummary'],
        'autoEnable': pageMap['autoEnable'],
        'prefixText': pageMap['prefixText'],
        'suffixText': pageMap['suffixText'],
        'navigateTo': pageMap['navigateTo'] is Map<String, dynamic>
            ? pageMap['navigateTo']
            : null,
        'visibilityCondition': pageMap['visibilityCondition'],
        'conditionalNavigateTo': pageMap['conditionalNavigateTo'],
        'conditions': pageMap['conditions'],
        'showAlertPopUp': pageMap['showAlertPopUp'],
        'showSecondaryAlertPopUp': pageMap['showSecondaryAlertPopUp'],
        'multiEntityConfig': pageMap['multiEntityConfig'],
        'preventScreenCapture': pageMap['preventScreenCapture'],
        'submitCondition': pageMap['submitCondition'],
        'secondaryActionLabel': pageMap['secondaryActionLabel'],
        'showLabelOutsideCard': pageMap['showLabelOutsideCard'],
        'analytics': pageMap['analytics'],
      };

      if (type == 'template') {
        (transformed['templates'] as Map<String, dynamic>)[pageKey] =
            transformedPage;
      } else {
        (transformed['pages'] as Map<String, dynamic>)[pageKey] =
            transformedPage;
      }
    }

    return transformed;
  } catch (e, stackTrace) {
    // Log and rethrow to propagate error to the outer try-catch
    debugPrint('Error inside transformJson: $e');
    debugPrint('$stackTrace');
    rethrow;
  }
}

/// Existing method kept as-is for UI string binding
dynamic resolveValue(dynamic value, dynamic contextData,
    {Map<String, dynamic>? widgetData, String? screenKey}) {
  final resolved = resolveValueRaw(value, contextData,
      widgetData: widgetData, screenKey: screenKey);
  return resolved;
}

/// New method to resolve values with enhanced logic, including fallback and support for multiple data sources
dynamic resolveNavigationDataValue({
  required dynamic rawValue,
  Map<String, dynamic>? stateFormData,
  dynamic stateWrapperFirst,
  required Map<String, dynamic> contextData,
}) {
  dynamic resolvedValue =
      resolveValue(rawValue, stateFormData ?? stateWrapperFirst);

  if (resolvedValue == null || resolvedValue == rawValue) {
    resolvedValue = resolveValue(rawValue, contextData);
  }

  // Fallback for unresolved template values like {{ec1}} when form data is
  // stored under nested keys such as eligibilityChecklist.ec1.
  if ((resolvedValue == null || resolvedValue == rawValue) &&
      rawValue is String &&
      rawValue.startsWith('{{') &&
      rawValue.endsWith('}}')) {
    final key = rawValue.substring(2, rawValue.length - 2).trim();

    final candidateKeys = <String>{
      key,
      'formData.$key',
      'contextData.$key',
    };

    for (final candidate in candidateKeys) {
      final candidateTemplate = '{{$candidate}}';

      final fromState =
          resolveValue(candidateTemplate, stateFormData ?? stateWrapperFirst);
      if (fromState != null && fromState != candidateTemplate) {
        return fromState;
      }

      final fromContext = resolveValue(candidateTemplate, contextData);
      if (fromContext != null && fromContext != candidateTemplate) {
        return fromContext;
      }
    }
  }

  return resolvedValue;
}

/// New method: resolves strings with multiple placeholders
/// Also supports localization keys mixed with templates, e.g.:
/// "HF_REFERRAL_INBOX_DATE {{ fn:formatDate(Model.date) }}"
/// Where "HF_REFERRAL_INBOX_DATE" is a localization key
String resolveTemplate(
  String template,
  dynamic contextData, {
  String? screenKey,
  dynamic localization,
  CrudStateData? stateData,
  Map<String, dynamic>? widgetData,
}) {
  if (!template.contains('{{')) {
    // No template placeholders, try to translate as localization key
    if (localization != null) {
      return _translateWithLocalization(template, localization);
    }
    return template;
  }

  // Find all {{placeholder}} patterns in the string
  final placeholderRegex = RegExp(r'\{\{(.+?)\}\}');
  final matches = placeholderRegex.allMatches(template);

  String result = template;

  // First, translate the non-placeholder parts if localization is provided
  if (localization != null) {
    // Split template by placeholders and translate each part
    int lastEnd = 0;
    final buffer = StringBuffer();

    for (final match in matches) {
      // Get text before this placeholder and translate it
      final textBefore = template.substring(lastEnd, match.start);
      if (textBefore.trim().isNotEmpty) {
        buffer.write(_translateWithLocalization(textBefore, localization));
      } else {
        buffer.write(textBefore);
      }
      // Keep the placeholder as-is for now
      buffer.write(match.group(0));
      lastEnd = match.end;
    }

    // Translate any remaining text after the last placeholder
    if (lastEnd < template.length) {
      final textAfter = template.substring(lastEnd);
      if (textAfter.trim().isNotEmpty) {
        buffer.write(_translateWithLocalization(textAfter, localization));
      } else {
        buffer.write(textAfter);
      }
    }

    result = buffer.toString();
  }

  // Now resolve all placeholders
  try {
    for (final match in matches) {
      final fullPlaceholder = match.group(0)!;
      final placeholder = match.group(1)!.trim();

      // Use existing resolveValueRaw to resolve the individual placeholder
      final resolvedValue = resolveValueRaw('{{$placeholder}}', contextData,
          screenKey: screenKey, stateData: stateData, widgetData: widgetData);

      // Replace the placeholder in the result string
      // For null values, use the string "null" so expressions like "x != null" work
      final valueStr = resolvedValue == null ? 'null' : resolvedValue.toString();
      result = result.replaceAll(fullPlaceholder, valueStr);
    }

    final finalResult = _translateWithLocalization(result, localization);

    if (kDebugMode && template.contains('{{')) {
      final suggestions = _isResolutionEmpty(finalResult)
          ? suggestResolverFixes(
              input: template,
              contextData: contextData,
            )
          : const <String>[];
      FlowDebugger().logResolver(
        input: template,
        resolvedValue: finalResult,
        resolverName: 'resolveTemplate',
        suggestions: suggestions,
      );
    }

    return finalResult;
  } catch (e, stackTrace) {
    if (kDebugMode) {
      FlowDebugger().logResolver(
        input: template,
        resolvedValue: null,
        resolverName: 'resolveTemplate',
        errorMessage: e.toString(),
        stackTrace: stackTrace.toString(),
      );
    }
    rethrow;
  }
}

/// A resolution is "empty" when the template survived unresolved (still
/// contains `{{...}}`), was replaced with the literal string "null", or came
/// back as an empty string. These are the cases where a suggester run adds
/// signal; a resolved non-empty value is never worth suggesting against.
bool _isResolutionEmpty(dynamic value) {
  if (value == null) return true;
  if (value is String) {
    if (value.isEmpty) return true;
    if (value == 'null') return true;
    if (value.contains('{{') && value.contains('}}')) return true;
  }
  return false;
}

/// Helper to translate using localization (supports FlowBuilderLocalization)
String _translateWithLocalization(String text, dynamic localization) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return text;

  // Bare numeric values (e.g. a resolved `.length` count or an id) must
  // not be sent through localization — a stale catalog row keyed on a
  // digit like "1"/"2" with an empty translation would wipe the cell.
  if (RegExp(r'^-?\d+(\.\d+)?$').hasMatch(trimmed)) {
    return text;
  }

  try {
    final translated = localization.translate(trimmed);
    // Preserve original whitespace
    if (text.startsWith(' ') || text.endsWith(' ')) {
      final leadingSpace = text.startsWith(' ') ? ' ' : '';
      final trailingSpace = text.endsWith(' ') ? ' ' : '';
      return '$leadingSpace$translated$trailingSpace';
    }
    return translated;
  } catch (_) {
    return text;
  }
}

/// New method: returns actual type (int, double, bool, list, map, entity, etc.)
/// Logs each resolution to [FlowDebugger] when running in debug mode.
dynamic resolveValueRaw(dynamic value, dynamic contextData,
    {Map<String, dynamic>? widgetData,
    String? screenKey,
    CrudStateData? stateData}) {
  // Only log templates in debug mode
  final isTemplate = kDebugMode &&
      value is String &&
      value.startsWith('{{') &&
      value.endsWith('}}');

  try {
    final result = _resolveValueRawImpl(value, contextData,
        widgetData: widgetData, screenKey: screenKey, stateData: stateData);

    if (isTemplate) {
      String? prefix;
      final path = value.replaceAll(RegExp(r'^\{\{|\}\}$'), '').trim();
      for (final p in [
        'itemData.',
        'parentData.',
        'formData.',
        'currentItem.',
        'contextData.',
        'item.',
        'widgetData.',
        'singleton.',
        'fn',
        'navigation.',
      ]) {
        if (path.startsWith(p)) {
          prefix = p;
          break;
        }
      }

      final suggestions = _isResolutionEmpty(result)
          ? suggestResolverFixes(
              input: value,
              contextData: contextData,
              matchedPrefix: prefix,
            )
          : const <String>[];
      FlowDebugger().logResolver(
        input: value,
        resolvedValue: result,
        resolverName: 'resolveValueRaw',
        matchedPrefix: prefix,
        contextData: contextData is Map
            ? Map<String, dynamic>.from(contextData)
            : <String, dynamic>{},
        suggestions: suggestions,
      );
    }

    return result;
  } catch (e, stackTrace) {
    if (isTemplate) {
      FlowDebugger().logResolver(
        input: value,
        resolvedValue: null,
        resolverName: 'resolveValueRaw',
        errorMessage: e.toString(),
        stackTrace: stackTrace.toString(),
      );
    }
    rethrow;
  }
}

/// Core implementation of resolveValueRaw (no logging).
dynamic _resolveValueRawImpl(dynamic value, dynamic contextData,
    {Map<String, dynamic>? widgetData,
    String? screenKey,
    CrudStateData? stateData}) {
  if (value is String) {
    if (!value.startsWith('{{') || !value.endsWith('}}')) {
      return value; // <-- direct return
    }
    final interpolationRegex = RegExp(r'^\{\{(.+?)\}\}$');
    final match = interpolationRegex.firstMatch(value.trim());
    if (match != null) {
      var path = match.group(1)!.trim();

      // Check if contextData is a structured evaluation context (has nested keys)
      final isStructuredContext = contextData is Map &&
          (contextData.containsKey('contextData') ||
              contextData.containsKey('currentItem') ||
              contextData.containsKey('itemData') ||
              contextData.containsKey('parentData') ||
              contextData.containsKey('formData'));

      // Handle itemData. prefix (new unified naming)
      if (path.startsWith('itemData.')) {
        if (isStructuredContext && contextData.containsKey('itemData')) {
          final innerPath = path.substring('itemData.'.length);
          return _resolvePath(contextData['itemData'], innerPath);
        }
        path = path.substring('itemData.'.length);
      }

      // Handle parentData. prefix (new unified naming)
      if (path.startsWith('parentData.')) {
        if (isStructuredContext && contextData.containsKey('parentData')) {
          final innerPath = path.substring('parentData.'.length);
          return _resolvePath(contextData['parentData'], innerPath);
        }
        path = path.substring('parentData.'.length);
      }

      // Handle formData. prefix (new unified naming)
      if (path.startsWith('formData.')) {
        if (isStructuredContext && contextData.containsKey('formData')) {
          final innerPath = path.substring('formData.'.length);
          return _resolvePath(contextData['formData'], innerPath);
        }
        path = path.substring('formData.'.length);
      }

      // Handle currentItem. prefix (for table row conditions) - legacy
      if (path.startsWith('currentItem.')) {
        if (isStructuredContext && contextData.containsKey('currentItem')) {
          final innerPath = path.substring('currentItem.'.length);
          return _resolvePath(contextData['currentItem'], innerPath);
        }
        // Fallback: strip prefix and resolve from root
        path = path.substring('currentItem.'.length);
      }

      // Handle contextData. prefix
      if (path.startsWith('contextData.')) {
        if (isStructuredContext && contextData.containsKey('contextData')) {
          // Resolve from nested contextData map
          final innerPath = path.substring('contextData.'.length);
          return _resolvePath(contextData['contextData'], innerPath);
        }
        // Legacy behavior: strip prefix and resolve from root
        path = path.substring('contextData.'.length);
      }

      // Handle item. prefix - legacy (maps to itemData)
      if (path.startsWith('item.')) {
        if (isStructuredContext && contextData.containsKey('item')) {
          final innerPath = path.substring('item.'.length);
          return _resolvePath(contextData['item'], innerPath);
        }
        // Legacy behavior: strip prefix and resolve from root
        path = path.substring('item.'.length);
      }

      // Handle widgetData. prefix (for filter selections, etc.)
      if (path.startsWith('widgetData.')) {
        if (isStructuredContext && contextData.containsKey('widgetData')) {
          final innerPath = path.substring('widgetData.'.length);
          return _resolvePath(contextData['widgetData'], innerPath);
        }
        // Fallback to widgetData parameter
        path = path.substring('widgetData.'.length);
        return widgetData != null ? _resolvePath(widgetData, path) : null;
      }

      // Handle singleton access
      if (path.startsWith('singleton.')) {
        path = path.substring('singleton.'.length);
        return _resolvePath(singletonToMap(), path);
      }

      // Handle functions like {{ fn:max(tasks.0.dose, 2) }}
      if (path.startsWith('fn')) {
        final fnRegex = RegExp(r'fn:(\w+)\((.*?)\)');
        final fnMatch = fnRegex.firstMatch(path);
        if (fnMatch != null) {
          final fnName = fnMatch.group(1)!;
          final argsExpr = fnMatch.group(2) ?? '';

          final resolvedArgs = argsExpr.trim().isEmpty
              ? <dynamic>[]
              : argsExpr.split(',').map((rawArg) {
                  final trimmed = rawArg.trim();

                  // Check if it's a quoted literal (string)
                  if (trimmed.startsWith("'") || trimmed.startsWith('"')) {
                    // Raw literal string
                    final unquoted =
                        trimmed.replaceAll(RegExp(r"""^['"]|['"]$"""), '');
                    return unquoted;
                  }

                  // Check if it's a number
                  final numValue = num.tryParse(trimmed);
                  if (numValue != null) {
                    return numValue;
                  }

                  // Otherwise, treat as a variable/path to resolve
                  final placeholder = '{{ $trimmed }}';
                  final resolved = resolveValueRaw(placeholder, contextData,
                      widgetData: widgetData,
                      screenKey: screenKey,
                      stateData: stateData);
                  return resolved;
                }).toList();

          return FunctionRegistry.call(
            fnName,
            resolvedArgs,
            stateData ?? CrudStateData({}, []),
          );
        }
      }

      // Check widgetData for unprefixed simple variables first
      if (widgetData != null && !path.contains('.')) {
        final widgetValue = widgetData[path];
        if (widgetValue != null) {
          return widgetValue;
        }
      }

      // Also check widgetData for dotted paths that might exist there
      if (widgetData != null && path.contains('.')) {
        final widgetValue = _resolvePath(widgetData, path);
        if (widgetValue != null) {
          return widgetValue;
        }
      }

      // Normal path resolution from contextData
      return _resolvePath(contextData, path);
    }
    return value;
  }
  return value;
}

/// Helper: Convert FlowBuilderSingleton into a Map<String, dynamic>
Map<String, dynamic> singletonToMap() {
  final s = FlowBuilderSingleton();
  return {
    "tenantId": s.tenantId,
    "loggedInUserUuid": s.loggedInUserUuid,
    "maxRadius": s.maxRadius,
    "projectId": s.projectId,
    "beneficiaryType": s.beneficiaryType,
    "projectType": s.projectType?.toJson(),
    "selectedProject": s.selectedProject?.toJson(),
    "boundary": s.boundary?.toJson(),
    // Selected boundary code plus its parent's, comma-separated for an `in`
    // search filter. The parent is the second-last segment of
    // materializedPath (codes joined by '.').
    "boundaryAndParentCodes": _boundaryAndParentCodes(s.boundary),
    "persistenceConfiguration": s.persistenceConfiguration?.toString(),
    "loggedInUser": s.loggedInUser?.toJson(),
    "userRoles": s.userRoles,
    "templateConfigs":
        s.templateConfigs?.map((k, v) => MapEntry(k, v.toJson())),
    "beneficiaryIdMinCount": s.beneficiaryIdMinCount,
    "activeDeliveryMethod": s.activeDeliveryMethod,
  };
}

String? _boundaryAndParentCodes(BoundaryModel? boundary) {
  final code = boundary?.code;
  if (code == null || code.isEmpty) return null;
  final parent = parentBoundaryCodeOf(boundary);
  return [if (parent != null && parent != code) parent, code].join(',');
}

/// Code of [boundary]'s parent: the second-last segment of its
/// materializedPath (codes joined by '.'), or null at the top level or
/// when the path is unknown. A worker-added settlement already carries its
/// parent's code.
String? parentBoundaryCodeOf(BoundaryModel? boundary) {
  if (boundary != null && boundary.isNewSettlement) return boundary.code;
  final segments = (boundary?.materializedPath ?? '')
      .split('.')
      .where((s) => s.isNotEmpty)
      .toList();
  return segments.length > 1 ? segments[segments.length - 2] : null;
}

/// Utility to resolve "contextData.householdModel.clientReferenceId" like paths
dynamic _resolvePath(dynamic root, String path) {
  var parts = path.split('.');

  dynamic current = root;
  for (var i = 0; i < parts.length; i++) {
    final part = parts[i];

    // ✅ If current is JSON string, decode it into Map/List
    if (current is String &&
        (current.trim().startsWith('{') || current.trim().startsWith('['))) {
      try {
        current = jsonDecode(current);
      } catch (_) {
        return null; // invalid JSON, stop
      }
    }

    // Handle array index like members[0]
    final listMatch = RegExp(r'^(\w+)\[(\d+)\]$').firstMatch(part);
    if (listMatch != null) {
      final key = listMatch.group(1)!;
      final index = int.parse(listMatch.group(2)!);

      if (current is Map && current.containsKey(key)) {
        final listVal = current[key];
        if (listVal is List && index < listVal.length) {
          current = listVal[index];
        } else {
          return null;
        }
      } else {
        return null;
      }
    }
    // Normal map lookup - handle both Map<String, dynamic> and Map<dynamic, dynamic>
    else if (current is Map) {
      if (!current.containsKey(part)) {
        return null;
      }
      current = current[part];

      // Special case: if current is a List<AdditionalField> and there are more parts
      // convert to a map for easier access
      if (current is List && i < parts.length - 1) {
        try {
          // Check if this is a List<AdditionalField> by checking first element
          if (current.isNotEmpty &&
              current.first is Map &&
              (current.first as Map).containsKey('key') &&
              (current.first as Map).containsKey('value')) {
            // Convert List<AdditionalField> to Map<String, dynamic>
            final fieldsMap = <String, dynamic>{};
            for (var field in current) {
              if (field is Map && field['key'] != null) {
                fieldsMap[field['key'].toString()] = field['value'];
              }
            }
            current = fieldsMap;
          }
        } catch (_) {
          // If conversion fails, continue with normal processing
        }
      }
    }
    // List access
    else if (current is List) {
      // Handle .length property access
      if (part == 'length') {
        current = current.length;
        continue;
      }

      // Handle 'first' and 'last' keywords
      if (part == 'first') {
        if (current.isEmpty) return null;
        current = current.first;
        continue;
      }
      if (part == 'last') {
        if (current.isEmpty) return null;
        current = current.last;
        continue;
      }

      final idx = int.tryParse(part);
      if (idx != null) {
        if (idx < 0 || idx >= current.length) return null;
        current = current[idx];
      } else {
        // Check if this is a List<AdditionalField> and we're looking for a key
        try {
          if (current.isNotEmpty &&
              current.first is Map &&
              (current.first as Map).containsKey('key') &&
              (current.first as Map).containsKey('value')) {
            // Search for the field with matching key
            for (var field in current) {
              if (field is Map && field['key'] == part) {
                current = field['value'];
                break;
              }
            }
            continue;
          }
        } catch (_) {
          // Fall through to type-based search
        }

        // Type-based search
        dynamic foundItem;
        for (var item in current) {
          try {
            // Use getEntityTypeName for EntityModel, fallback to runtimeType for others
            final typeString = item is EntityModel
                ? getEntityTypeName(item).toLowerCase()
                : item.runtimeType.toString().toLowerCase();
            if (typeString == part.toLowerCase()) {
              foundItem = item;
              break;
            }
          } catch (e) {
            // Ignore
          }
        }

        if (foundItem != null) {
          current = foundItem;
        } else {
          return null;
        }
      }
    }
    // EntityModel access
    else if (current is EntityModel) {
      final map = current.toMap();
      if (map.containsKey(part)) {
        current = map[part];
      } else {
        return null;
      }
    }
    // If it's an object (like EntityModel), try .toJson()
    else {
      try {
        if (current.toJson() is Map<String, dynamic>) {
          final map = current.toJson() as Map<String, dynamic>;
          current = map[part];
        } else {
          return null;
        }
      } catch (_) {
        return null;
      }
    }
  }
  if (current is List) {
    return current;
  }
  if (current is EntityModel) {
    return current;
  }
  if (current is num) {
    return current;
  }
  if (current is Map) {
    return current;
  }
  return current?.toString();
}

Map<String, dynamic> flattenFormData(Map<String, dynamic> data,
    {String parentKey = ''}) {
  final Map<String, dynamic> flatMap = {};

  data.forEach((key, value) {
    final newKey = parentKey.isEmpty ? key : '$parentKey.$key';

    if (value is Map<String, dynamic>) {
      // Recursively flatten nested maps
      flatMap.addAll(flattenFormData(value, parentKey: newKey));
    } else {
      // Replace null with empty string
      flatMap[newKey] = value ?? '';
    }
  });

  return flatMap;
}

/// Resolves static localization keys from input string.
/// Static parts (outside of {{}}) are translated using localization.
/// Dynamic parts (inside {{}}) are preserved as-is.
String resolveStaticString(
  dynamic input,
  dynamic localization,
) {
  if (input is! String) return input?.toString() ?? '';

  final regex = RegExp(r'{{.*?}}');
  final buffer = StringBuffer();
  int lastIndex = 0;

  for (final match in regex.allMatches(input)) {
    // Static part before {{ }}
    final staticPart = input.substring(lastIndex, match.start).trim();
    if (staticPart.isNotEmpty) {
      final translated = _tryTranslate(staticPart, localization);
      buffer.write(translated);
      buffer.write(' ');
    }

    // Dynamic part → keep as-is
    buffer.write(input.substring(match.start, match.end));
    buffer.write(' ');

    lastIndex = match.end;
  }

  // Remaining static part
  if (lastIndex < input.length) {
    final remaining = input.substring(lastIndex).trim();
    if (remaining.isNotEmpty) {
      final translated = _tryTranslate(remaining, localization);
      buffer.write(translated);
    }
  }

  return buffer.toString().trim();
}

/// Helper to safely translate using localization
String _tryTranslate(String key, dynamic localization) {
  if (localization == null) return key;
  try {
    return localization.translate(key) ?? key;
  } catch (_) {
    return key;
  }
}

/// Generates a unique instance ID for a page
/// Format: {screenType}_{pageName}_{timestamp}
String generateInstanceId(String pageName) {
  return '${pageName}_${DateTime.now().millisecondsSinceEpoch}';
}

/// Gets instanceId from navigationParams or generates a new one
String getOrGenerateInstanceId(
  Map<String, dynamic>? navigationParams,
  String pageName,
) {
  return navigationParams?['_instanceId'] as String? ??
      generateInstanceId(pageName);
}

/// Creates a composite key from pageName and instanceId
/// Format: {pageName}::{instanceId}
String createCompositeKey(String pageName, String instanceId) {
  return '$pageName::$instanceId';
}

/// Returns the type name of an EntityModel as a string.
/// This function uses `is` checks instead of runtimeType.toString()
/// to ensure it works correctly in release mode with obfuscation enabled.
String getEntityTypeName(EntityModel entity) {
  if (entity is HouseholdModel) return 'HouseholdModel';
  if (entity is IndividualModel) return 'IndividualModel';
  if (entity is HouseholdMemberModel) return 'HouseholdMemberModel';
  if (entity is ProjectBeneficiaryModel) return 'ProjectBeneficiaryModel';
  if (entity is TaskModel) return 'TaskModel';
  if (entity is ProjectFacilityModel) return 'ProjectFacilityModel';
  if (entity is ProductVariantModel) return 'ProductVariantModel';
  if (entity is StockModel) return 'StockModel';
  if (entity is PgrServiceModel) return 'PgrServiceModel';
  if (entity is StockReconciliationModel) return 'StockReconciliationModel';
  if (entity is HFReferralModel) return 'HFReferralModel';
  if (entity is ReferralModel) return 'ReferralModel';
  if (entity is IdentifierModel) return 'IdentifierModel';
  if (entity is AddressModel) return 'AddressModel';
  if (entity is SideEffectModel) return 'SideEffectModel';
  if (entity is FacilityModel) return 'FacilityModel';
  if (entity is ProjectTypeModel) return 'ProjectTypeModel';
  if (entity is PgrComplaintModel) return 'PgrComplaintModel';
  if (entity is PgrAddressModel) return 'PgrAddressModel';
  if (entity is UserActionModel) return 'UserActionModel';
  // Fallback for unknown types - use runtimeType (may not work with obfuscation)
  return entity.runtimeType.toString();
}
