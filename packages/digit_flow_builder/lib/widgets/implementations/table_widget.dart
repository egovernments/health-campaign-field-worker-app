import 'dart:convert';

import 'package:digit_ui_components/constants/AppView.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/table_cell.dart';
import 'package:digit_ui_components/widgets/molecules/digit_table.dart';
import 'package:flutter/material.dart';

import '../../action_handler/action_config.dart';
import '../../blocs/flow_crud_bloc.dart';
import '../../utils/conditional_evaluator.dart';
import '../../utils/utils.dart';
import '../../widget_registry.dart';
import '../localization_context.dart';
import '../resolved_flow_widget.dart';

class TableWidget extends ResolvedFlowWidget {
  @override
  String get format => 'table';

  @override
  Widget buildResolved(
    Map<String, dynamic> json,
    BuildContext context,
    void Function(ActionConfig) onAction,
    ResolvedWidgetContext resolved,
  ) {
    final stateData = resolved.stateData;
    final localization = resolved.localization;

    // Use compositeKey for registry operations (includes instanceId for proper isolation)
    final compositeKey = resolved.compositeKey ?? resolved.screenKey;

    // Get navigation params for visibility evaluation
    final navigationParams = compositeKey != null
        ? FlowCrudStateRegistry().getNavigationParams(compositeKey) ?? {}
        : <String, dynamic>{};

    // Build evaluation context with navigation params
    final evalContext = {
      ...resolved.evalContext,
      'navigation': navigationParams,
      // Legacy support for existing templates
      'currentItem': resolved.state.itemData,
    };

    // Check visibility condition
    final visible = ConditionalEvaluator.evaluate(
      json['visible'] ?? true,
      evalContext,
      screenKey: resolved.screenKey,
    );

    if (visible == false) {
      return const SizedBox.shrink();
    }

    final data = Map<String, dynamic>.from(json['data'] ?? {});

    // Store raw column configuration for later evaluation
    final rawColumns = (data['columns'] as List<dynamic>?) ?? [];

    // Create column headers with resolved templates
    final columns =
        rawColumns.where((col) => col['isActive'] != false).map((col) {
      final cellValue = col['cellValue'];
      final headerTemplate = col['header']?.toString() ?? '';

      // Resolve header template using evalContext (supports {{formData.x}}, {{itemData.x}}, etc.)
      final resolvedHeader = resolveTemplate(headerTemplate, evalContext,
          screenKey: resolved.screenKey);
      final header = localization?.translate(resolvedHeader) ?? resolvedHeader;

      return DigitTableColumn(
        header: header,
        cellValue: cellValue is String ? cellValue : jsonEncode(cellValue),
        width: _widthToFitHeader(context, header),
      );
    }).toList();

    // Step 1: Resolve data source from either 'rows' or 'source' (both should point to same data)
    List<dynamic> sourceList = [];

    // Prefer 'rows' if specified, fallback to 'source'
    final dataSourceKey = data['rows'] ?? data['source'];

    if (dataSourceKey != null) {
      final rowsKey = dataSourceKey.toString();

      // Strip {{ }} if present
      String cleanKey = rowsKey;
      if (rowsKey.startsWith('{{') && rowsKey.endsWith('}}')) {
        cleanKey = rowsKey.substring(2, rowsKey.length - 2).trim();
      }

      // Case 1: Singleton path
      if (cleanKey.startsWith("singleton")) {
        final resolvedSource = resolveValueRaw("{{ $cleanKey }}", null,
            screenKey: resolved.screenKey);
        if (resolvedSource is List) {
          sourceList = resolvedSource;
        } else if (resolvedSource != null) {
          sourceList = [resolvedSource];
        }
      }
      // Case 2: If the current item already has this source (table inside listView)
      else if (resolved.state.itemData != null &&
          (resolved.state.itemData?[cleanKey] != null)) {
        final localSource = resolveValueRaw(
            "{{ $cleanKey }}", resolved.state.itemData,
            screenKey: resolved.screenKey);
        if (localSource is List) {
          sourceList = localSource;
        } else if (localSource != null) {
          sourceList = [localSource];
        }
      }
      // Case 3: Try modelMap first for named entities like 'stock', 'productVariant'
      else if (stateData?.modelMap != null &&
          stateData!.modelMap.containsKey(cleanKey)) {
        final localSource = stateData.modelMap[cleanKey];
        if (localSource is List) {
          sourceList = List<dynamic>.from(localSource as List);
        }
      }
      // Case 4: Fallback to resolving from rawState
      else if (stateData != null) {
        final localSource = resolveValueRaw(rowsKey, evalContext,
            screenKey: resolved.screenKey);
        if (localSource is List) {
          sourceList = localSource;
        } else if (localSource != null) {
          sourceList = [localSource];
        }
      }
    }

    if (sourceList.isEmpty) return const SizedBox.shrink();

    final rows = sourceList.asMap().entries.map((entry) {
      final rowItem = entry.value;

      // Build evaluation context for cell values
      // Uses evalContext as base, with row-specific 'item' and 'itemData' override
      final cellEvalContext = {
        ...evalContext,
        'item': rowItem,
        'itemData':
            rowItem is Map<String, dynamic> ? rowItem : null // Legacy support
      };

      return DigitTableRow(
        tableRow: rawColumns.asMap().entries.map((entry) {
          final colIndex = entry.key;
          final colConfig = entry.value;

          // Get the raw cellValue configuration
          // Resolve static localization keys from cellValue (text without {{}})
          final rawCellValue = colConfig['cellValue'] is String
              ? resolveStaticString(colConfig['cellValue'], localization)
              : colConfig['cellValue'];

          final cellValue = ConditionalEvaluator.evaluate(
              rawCellValue, cellEvalContext,
              screenKey: resolved.screenKey, stateData: stateData);

          // cellValue should already be resolved by ConditionalEvaluator
          // Just convert to string
          final finalText = cellValue?.toString() ?? '';

          final displayText = finalText != "null"
              ? (localization?.translate(finalText) ?? finalText)
              : "--";

          return DigitTableData(
            displayText,
            cellKey: rawCellValue is Map
                ? 'conditional_$colIndex'
                : rawCellValue?.toString() ?? '',
            widget: Text(
              displayText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
      );
    }).toList();

    return SizedBox(
      height: rows.length * 52.0 + 64,
      child: DigitTable(
        enableBorder: true,
        withRowDividers: false,
        // withColumnDividers must be `true` to avoid a header-cell width
        // miscalculation in `digit_ui_components` table_header.dart: when
        // false, the inner container adds an extra 8 px right padding that
        // the header Text's width does not account for, so long headers
        // spill 8 px into the neighbouring column and read as overlap.
        withColumnDividers: true,
        showSelectedState: false,
        showPagination: false,
        columns: columns,
        rows: rows,
      ),
    );
  }

  /// Width for a column whose header would not fit `DigitTable`'s default
  /// text-column width, or null to keep that default.
  ///
  /// Every text column defaults to 140 px on mobile (170 tablet, 202
  /// desktop) whatever its header says. The header cell pads its text by
  /// spacer4 on both sides but sizes the text box as if only one side were
  /// padded, so a header a little too long is drawn past its cell instead
  /// of being ellipsised. On the last column that overflow is cut off at
  /// the table edge (e.g. the Stock Report Details table).
  double? _widthToFitHeader(BuildContext context, String header) {
    final theme = Theme.of(context);
    final textPainter = TextPainter(
      text: TextSpan(
        text: header,
        style: theme.digitTextTheme(context).headingS,
      ),
      maxLines: 1,
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();

    final spacers = theme.spacerTheme;
    final neededWidth =
        textPainter.width + 2 * spacers.spacer4 + spacers.spacer1;

    // Mirror DigitTable's defaults and the factor it applies to an
    // explicit width, so the column ends up exactly `neededWidth` wide.
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = AppView.isMobileView(screenSize);
    final isTablet = AppView.isTabletView(screenSize);
    final defaultWidth = isMobile
        ? 140.0
        : isTablet
            ? 170.0
            : 202.0;
    if (neededWidth <= defaultWidth) return null;

    final widthScale = isMobile
        ? 0.7
        : isTablet
            ? 0.85
            : 1.0;
    return neededWidth / widthScale;
  }
}
