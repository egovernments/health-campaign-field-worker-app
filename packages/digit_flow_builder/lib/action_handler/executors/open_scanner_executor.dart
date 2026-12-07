import 'dart:convert';

import 'package:digit_scanner/blocs/scanner.dart';
import 'package:digit_scanner/pages/qr_scanner.dart';
import 'package:digit_scanner/router/digit_scanner_router.gm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/flow_crud_bloc.dart';
import '../../utils/interpolation.dart';
import '../../utils/utils.dart';
import '../../widget_registry.dart';
import '../action_config.dart';
import '../action_handler.dart';
import 'action_executor.dart';

/// Executor for OPEN_SCANNER action type
/// Opens the scanner page and handles the scanned result
///
/// Usage in config:
/// ```json
/// {
///   "actionType": "OPEN_SCANNER",
///   "properties": {
///     "scanType": "qr",           // "qr", "barcode", or "any"
///     "fieldName": "scannedMrn",  // Field to store scanned value
///     "singleValue": true,        // Single scan mode
///     "quantity": 1,              // Number of items to scan
///     "isGS1code": false,         // GS1 barcode mode
///     "onSuccess": [...],         // Actions to execute after successful scan
///     "onError": [...]            // Actions to execute on error
///   }
/// }
/// ```
class OpenScannerExecutor extends ActionExecutor {
  @override
  bool canHandle(String actionType) => actionType == 'OPEN_SCANNER';

  @override
  Future<Map<String, dynamic>> execute(
    ActionConfig action,
    BuildContext context,
    Map<String, dynamic> contextData,
  ) async {
    final properties = action.properties;

    // Scanner configuration
    final scanType = properties['scanType'] as String? ?? 'qr';
    final fieldName = properties['fieldName'] as String? ?? 'scannedData';
    final singleValue = properties['singleValue'] as bool? ?? true;
    final scanLimit = properties['scanLimit'];
    final quantity = scanLimit is String
        ? (int.tryParse(scanLimit) ?? 1)
        : (scanLimit as int? ?? 1);
    final isGS1code = properties['isGS1'] as bool? ?? false;
    // When true, attempt to JSON-decode the scanned value and spread its
    // top-level keys into formData/contextData so onSuccess actions can
    // reference them as `{{key}}` directly. Backward compatible — without
    // the flag, the scanned value is stored only at `fieldName` as before.
    final parseJson = properties['parseJson'] == true;

    // Get onSuccess and onError actions
    final onSuccessActions = properties['onSuccess'] as List<dynamic>?;
    final onErrorActions = properties['onError'] as List<dynamic>?;

    // Get current screen key - try CrudItemContext first (has correct format),
    // then fall back to route args
    final crudCtx = CrudItemContext.of(context);
    final screenKey = crudCtx?.screenKey ?? getScreenKeyFromArgs(context);

    // Get composite key for FlowCrudStateRegistry operations
    final compositeKey = getCompositeKey(context, screenKey: screenKey);

    try {
      final scannerBloc = context.read<DigitScannerBloc>();

      // Reset scanner state before opening
      scannerBloc.add(
        const DigitScannerEvent.handleScanner(
          barCode: [],
          qrCode: [],
        ),
      );

      // Navigate to scanner and await return
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (scannerContext) => DigitScannerPage(
            quantity: quantity,
            isGS1code: isGS1code,
            singleValue: singleValue,
          ),
          // settings: const RouteSettings(name: '/qr-scanner'),
          // Same name as when the scanner is opened through the router, so
          // telemetry reports one name for it.
          settings: const RouteSettings(name: DigitScannerRoute.name),
        ),
      );

      // User has returned from scanner - process the scanned data
      final scannerState = scannerBloc.state;
      String? scannedValue;

      // Extract scanned value based on scan type
      if (scanType == 'qr' && scannerState.qrCodes.isNotEmpty) {
        scannedValue = scannerState.qrCodes.lastOrNull;
      } else if (scanType == 'barcode' && scannerState.barCodes.isNotEmpty) {
        scannedValue = scannerState.barCodes.lastOrNull?.toString();
      } else if (scanType == 'any') {
        if (scannerState.qrCodes.isNotEmpty) {
          scannedValue = scannerState.qrCodes.lastOrNull;
        } else if (scannerState.barCodes.isNotEmpty) {
          scannedValue = scannerState.barCodes.lastOrNull?.toString();
        }
      }

      // If we have a scanned value, process it
      if (scannedValue != null && scannedValue.isNotEmpty) {
        debugPrint('OPEN_SCANNER: Scanned value: $scannedValue');

        // Optionally decode the scanned value as a JSON object so its
        // top-level keys are spread into formData/contextData. When the
        // caller asked for JSON parsing but the payload isn't a valid
        // JSON object, route to onError instead of running onSuccess
        // with an empty parsedFields (which would propagate garbage
        // downstream).
        Map<String, dynamic> parsedFields = const {};
        bool parseJsonFailed = false;
        String? parseJsonError;
        if (parseJson) {
          try {
            final decoded = jsonDecode(scannedValue);
            if (decoded is Map<String, dynamic>) {
              // Normalize blank string values to null. QR payloads from
              // older encoders (or any producer that stringifies missing
              // optional fields) carry `""` which downstream validators
              // reject — JSON-conventional semantics treat empty == absent.
              parsedFields = {
                for (final entry in decoded.entries)
                  entry.key:
                      (entry.value is String && (entry.value as String).isEmpty)
                          ? null
                          : entry.value,
              };
            } else {
              parseJsonFailed = true;
              parseJsonError =
                  'parseJson expected a JSON object, got ${decoded.runtimeType}';
              debugPrint('OPEN_SCANNER: $parseJsonError');
            }
          } catch (e) {
            parseJsonFailed = true;
            parseJsonError = 'parseJson decode failed: $e';
            debugPrint('OPEN_SCANNER: $parseJsonError');
          }
        }

        if (parseJsonFailed) {
          if (onErrorActions != null && onErrorActions.isNotEmpty) {
            Map<String, dynamic> errorContext = {
              ...contextData,
              'errorType': 'parseError',
              'errorMessage': parseJsonError ?? 'Invalid QR payload',
              fieldName: scannedValue,
            };
            return await ActionHandler.executeActions(
              onErrorActions,
              context,
              errorContext,
            );
          }
          return contextData;
        }

        // Update form data in FlowCrudStateRegistry
        if (compositeKey != null) {
          final currentState = FlowCrudStateRegistry().get(compositeKey);
          final formData = currentState?.formData ?? {};
          final existingStateWrapper = currentState?.stateWrapper;

          final updatedFormData = {
            ...formData,
            fieldName: scannedValue,
            ...parsedFields,
          };
          final updatedState = (currentState ?? const FlowCrudState()).copyWith(
            formData: updatedFormData,
            stateWrapper: existingStateWrapper, // Preserve stateWrapper
          );

          FlowCrudStateRegistry().update(compositeKey, updatedState);

          // Return updated context with scanned value and preserve stateWrapper
          Map<String, dynamic> updatedContext = {
            ...contextData,
            fieldName: scannedValue,
            ...parsedFields,
            'formData': updatedFormData,
            'stateWrapper': existingStateWrapper,
          };

          // Execute onSuccess actions if provided
          if (onSuccessActions != null && onSuccessActions.isNotEmpty) {
            debugPrint('OPEN_SCANNER: Executing onSuccess actions');

            // Resolve any template values in the actions using scanned value
            final resolvedActions = _resolveActionsWithContext(
              onSuccessActions,
              {fieldName: scannedValue, ...updatedFormData},
            );

            // Execute onSuccess actions directly
            updatedContext = await ActionHandler.executeActions(
              resolvedActions,
              context,
              updatedContext,
            );
          }

          return updatedContext;
        }
      } else {
        // No value scanned - check for errors
        if (scannerState.error != null && scannerState.error!.isNotEmpty) {
          debugPrint('OPEN_SCANNER: Scanner error: ${scannerState.error}');

          if (onErrorActions != null && onErrorActions.isNotEmpty) {
            Map<String, dynamic> errorContext = {
              ...contextData,
              'errorType': 'scanError',
              'errorMessage': scannerState.error,
            };

            // Execute onError actions directly
            return await ActionHandler.executeActions(
              onErrorActions,
              context,
              errorContext,
            );
          }
        }
      }
    } catch (e, stackTrace) {
      debugPrint('OPEN_SCANNER: Error: $e');
      debugPrint('Stack trace: $stackTrace');

      if (onErrorActions != null && onErrorActions.isNotEmpty) {
        Map<String, dynamic> errorContext = {
          ...contextData,
          'errorType': 'exception',
          'errorMessage': e.toString(),
        };

        // Execute onError actions directly
        return await ActionHandler.executeActions(
          onErrorActions,
          context,
          errorContext,
        );
      }
    }

    return contextData;
  }

  /// Resolves template values in actions using the provided context data
  List<dynamic> _resolveActionsWithContext(
    List<dynamic> actions,
    Map<String, dynamic> contextData,
  ) {
    return actions.map((action) {
      if (action is Map<String, dynamic>) {
        return _resolveMapTemplates(action, contextData);
      }
      return action;
    }).toList();
  }

  /// Recursively resolves template values in a map
  Map<String, dynamic> _resolveMapTemplates(
    Map<String, dynamic> map,
    Map<String, dynamic> contextData,
  ) {
    final resolved = <String, dynamic>{};

    for (final entry in map.entries) {
      final key = entry.key;
      final value = entry.value;

      if (value is String) {
        // Only resolve if the local context can actually satisfy the template;
        // otherwise keep the original string so downstream executors (which
        // have richer context, e.g. stateWrapper in NavigationExecutor) can
        // resolve it themselves. Never let this stage collapse an unresolved
        // template into `null` and swallow it.
        final maybeResolved = resolveValue(value, contextData);
        resolved[key] = maybeResolved ?? value;
      } else if (value is Map<String, dynamic>) {
        resolved[key] = _resolveMapTemplates(value, contextData);
      } else if (value is List) {
        resolved[key] = value.map((item) {
          if (item is String) {
            final maybeResolved = resolveValue(item, contextData);
            return maybeResolved ?? item;
          } else if (item is Map<String, dynamic>) {
            return _resolveMapTemplates(item, contextData);
          }
          return item;
        }).toList();
      } else {
        resolved[key] = value;
      }
    }

    return resolved;
  }
}
