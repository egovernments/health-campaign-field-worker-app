/// QueryBuilder provides static utilities for building SQL queries, where clauses, and argument lists from filters.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:digit_crud_bloc/models/global_search_params.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:drift/drift.dart' hide OrderBy;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart' as debug;

class QueryBuilder {
  /// Tables we've already logged an EXPLAIN QUERY PLAN for in this session.
  /// EXPLAIN QUERY PLAN is a debug-only diagnostic — running it once per
  /// (table, filter-column set) is enough to tell us whether SQLite is
  /// hitting an index or falling back to a full-table SCAN.
  static final Set<String> _planLogged = <String>{};

  /// Emits an `EXPLAIN QUERY PLAN` line for a lookup on [table] filtered by
  /// [filterColumns]. One-shot per unique (table, columns) tuple. Fires only
  /// in debug builds. If the plan says `SCAN <table>` instead of
  /// `SEARCH <table> USING INDEX ...`, we know the index isn't being used
  /// and can chase it (missing index, stats not populated, planner picking
  /// wrong path, etc.).
  static Future<void> _logQueryPlan(
    LocalSqlDataStore sql,
    String table,
    List<String> filterColumns,
  ) async {
    if (!kDebugMode) return;
    final key = '$table|${(filterColumns..sort()).join(",")}';
    if (!_planLogged.add(key)) return;
    if (filterColumns.isEmpty) return;
    try {
      final tableSnake = camelToSnake(table);
      final where = filterColumns
          .map((c) => '${camelToSnake(c)} = ?')
          .join(' AND ');
      final placeholders =
          List<Variable>.filled(filterColumns.length, const Variable(''));
      final planRows = await sql
          .customSelect(
            'EXPLAIN QUERY PLAN SELECT * FROM $tableSnake WHERE $where',
            variables: placeholders,
          )
          .get();
      final buf = StringBuffer('[QueryPlan] $tableSnake WHERE $where\n');
      for (final row in planRows) {
        buf.writeln('  ${row.data}');
      }
      debug.debugPrint(buf.toString());
    } catch (e) {
      debug.debugPrint('[QueryPlan] $table failed: $e');
    }
  }

  /// Looks up a dynamic table by camelCase name.
  static TableInfo<Table, Object?> _tableInfo(
      LocalSqlDataStore sql, String tableName) {
    return sql.allTables.firstWhere(
      (t) => t.actualTableName == camelToSnake(tableName),
      orElse: () => throw Exception('Table $tableName not found'),
    );
  }

  /// Looks up a column on a dynamic table by camelCase name.
  static GeneratedColumn<Object> _columnOf(
      TableInfo<Table, Object?> table, String columnCamel) {
    final snake = camelToSnake(columnCamel);
    return table.$columns.firstWhere(
      (c) => c.$name == snake,
      orElse: () => throw Exception(
          'Column $columnCamel not found in ${table.actualTableName}'),
    );
  }

  /// The extra field of a record that was merged into another record. The value
  /// is the clientReferenceId of the individual that was kept. The dedupe
  /// service writes it on the household member and on the project beneficiary.
  static const String mergedIntoKey = 'mergedInto';

  /// Keeps a merged record out of every search, or null when [table] has none.
  ///
  /// A person is hidden with their household member. A household is hidden when
  /// all its members were merged away.
  static Expression<bool>? hideMergedExpression(
    LocalSqlDataStore sql,
    String table,
  ) {
    final info = _tableInfo(sql, table);
    switch (info.actualTableName) {
      case 'household_member':
      case 'project_beneficiary':
        return _isMerged(info).not();
      case 'individual':
        return notExistsQuery(_membersOf(sql, info, 'individualClientReferenceId')
          ..where(_isMerged(_tableInfo(sql, 'householdMember'))));
      case 'household':
        final merged = _isMerged(_tableInfo(sql, 'householdMember'));
        return notExistsQuery(
                _membersOf(sql, info, 'householdClientReferenceId')
                  ..where(merged)) |
            existsQuery(_membersOf(sql, info, 'householdClientReferenceId')
              ..where(merged.not()));
      default:
        return null;
    }
  }

  /// Hides merged rows of a table that a cross-table subquery reads.
  static void _hideMergedIn(
    JoinedSelectStatement subquery,
    TableInfo<Table, Object?> table,
  ) {
    if (const {'household_member', 'project_beneficiary'}
        .contains(table.actualTableName)) {
      subquery.where(_isMerged(table).not());
    }
  }

  static Expression<bool> _isMerged(TableInfo<Table, Object?> table) {
    final extra = _columnOf(table, 'additionalFields') as Expression<String>;
    return extra.isNotNull() & extra.like('%"$mergedIntoKey"%');
  }

  static JoinedSelectStatement _membersOf(
    LocalSqlDataStore sql,
    TableInfo<Table, Object?> owner,
    String memberField,
  ) {
    final member = _tableInfo(sql, 'householdMember');
    return sql.selectOnly(member)
      ..addColumns([_columnOf(member, 'clientReferenceId')])
      ..where((_columnOf(member, memberField) as Expression<String>).equalsExp(
          _columnOf(owner, 'clientReferenceId') as Expression<String>));
  }

  /// Builds a Drift `Expression<bool>` representing
  /// `primaryKeyColumn IN (SELECT path.last.localKey FROM path.first.from
  ///   [INNER JOIN ...] WHERE <filtersOnFirstTable>)`.
  ///
  /// This lets SQLite plan the multi-table join + filter as one statement,
  /// using indexes on each joined column. It replaces the previous pipeline
  /// of materializing primary-key sets in Dart and re-binding them as a
  /// large IN(...) clause.
  static Expression<bool> buildPrimaryKeySubqueryExpression({
    required LocalSqlDataStore sql,
    required List<RelationshipMapping> path,
    required List<SearchFilter> filtersOnFirstTable,
    required GeneratedColumn<Object> primaryKeyColumn,
    bool negate = false,
  }) {
    if (path.isEmpty) {
      throw ArgumentError('Relationship path must not be empty');
    }

    final firstTable = _tableInfo(sql, path.first.from);
    final lastRel = path.last;
    final projectTable = _tableInfo(sql, lastRel.from);
    final projectColumn = _columnOf(projectTable, lastRel.localKey);

    final subquery = sql.selectOnly(firstTable, distinct: true)
      ..addColumns([projectColumn]);

    // INNER JOIN every hop except the last (whose `to` table is the primary
    // table — we don't need to join it, the FK on `from` already suffices).
    final joins = <Join>[];
    for (var i = 0; i < path.length - 1; i++) {
      final rel = path[i];
      final fromTable = _tableInfo(sql, rel.from);
      final toTable = _tableInfo(sql, rel.to);
      final localCol = _columnOf(fromTable, rel.localKey);
      final foreignCol = _columnOf(toTable, rel.foreignKey);
      // FK columns in this schema are TEXT; cast both sides to compare.
      joins.add(innerJoin(
        toTable,
        (localCol as Expression<String>)
            .equalsExp(foreignCol as Expression<String>),
      ));
    }
    if (joins.isNotEmpty) {
      subquery.join(joins);
    }
    for (final rel in path) {
      _hideMergedIn(subquery, _tableInfo(sql, rel.from));
    }

    // Filters apply to the first (originally-rooted) related table.
    for (final filter in filtersOnFirstTable) {
      if (_isWithin(filter.operator)) {
        final expr = _buildWithinBoundingBoxExpression(firstTable, filter);
        if (expr != null) subquery.where(expr);
        continue;
      }
      if (filter.operator == 'containsAll') {
        final expr = _buildContainsAllExpression(firstTable, filter);
        if (expr != null) subquery.where(expr);
        continue;
      }
      if (filter.operator == 'equalsAny') {
        final expr = _buildEqualsAnyExpression(firstTable, filter);
        if (expr != null) subquery.where(expr);
        continue;
      }
      final col = _columnOf(firstTable, filter.field);
      final expr = _filterToExpression(col, filter);
      if (expr != null) subquery.where(expr);
    }

    // primaryKey IN (subquery) or NOT IN (subquery) when negated
    final inExpr =
        (primaryKeyColumn as Expression<String>).isInQuery(subquery);
    return negate ? inExpr.not() : inExpr;
  }

  /// Builds a single `primary_pk IN (SELECT pivot_fk FROM pivot
  ///   INNER JOIN related_table_1 …
  ///   INNER JOIN related_table_2 …
  ///   WHERE all_filters)` expression that combines multiple related-table
  /// filter groups into ONE subquery — provided every group's path ends at
  /// the same pivot table (the table directly connected to primary).
  ///
  /// When that condition holds, this replaces N separately-materialized
  /// `pk IN (subN)` clauses with a single subquery SQLite can plan as one
  /// statement, picking the most selective filter first. Major win for both
  /// COUNT and the data query when COUNT enumerates large result sets.
  ///
  /// Returns null when the input paths don't share a pivot — the caller
  /// must fall back to one subquery per related table.
  static Expression<bool>? buildCombinedSubqueryExpression({
    required LocalSqlDataStore sql,
    required List<
            ({List<RelationshipMapping> path, List<SearchFilter> filters})>
        pathFilterPairs,
    required GeneratedColumn<Object> primaryKeyColumn,
  }) {
    if (pathFilterPairs.isEmpty) return null;
    for (final pair in pathFilterPairs) {
      if (pair.path.isEmpty) return null;
    }

    // Pivot = the `from` table of the last hop (the one connecting to primary).
    // All paths must share the same pivot for the combine to be valid.
    final pivotTable = pathFilterPairs.first.path.last.from;
    final pivotFkField = pathFilterPairs.first.path.last.localKey;
    for (final pair in pathFilterPairs) {
      if (pair.path.last.from != pivotTable ||
          pair.path.last.localKey != pivotFkField) {
        return null; // paths diverge before primary; can't combine
      }
    }

    final pivotInfo = _tableInfo(sql, pivotTable);
    final pivotFkColumn = _columnOf(pivotInfo, pivotFkField);

    final subquery = sql.selectOnly(pivotInfo, distinct: true)
      ..addColumns([pivotFkColumn]);

    final joinedTables = <String>{pivotTable};
    final joins = <Join>[];

    // Walk each path BACKWARD from pivot toward the originally-filtered table,
    // so every join condition references tables already in scope.
    for (final pair in pathFilterPairs) {
      for (var i = pair.path.length - 2; i >= 0; i--) {
        final rel = pair.path[i];
        if (joinedTables.contains(rel.from)) continue;

        final fromInfo = _tableInfo(sql, rel.from);
        final toInfo = _tableInfo(sql, rel.to);
        final localCol = _columnOf(fromInfo, rel.localKey);
        final foreignCol = _columnOf(toInfo, rel.foreignKey);

        joins.add(innerJoin(
          fromInfo,
          (localCol as Expression<String>)
              .equalsExp(foreignCol as Expression<String>),
        ));
        joinedTables.add(rel.from);
      }
    }
    if (joins.isNotEmpty) subquery.join(joins);
    for (final joined in joinedTables) {
      _hideMergedIn(subquery, _tableInfo(sql, joined));
    }

    // Apply each group's filters on its originally-rooted table.
    for (final pair in pathFilterPairs) {
      final filterTable = _tableInfo(sql, pair.path.first.from);
      for (final filter in pair.filters) {
        if (_isWithin(filter.operator)) {
          final expr = _buildWithinBoundingBoxExpression(filterTable, filter);
          if (expr != null) subquery.where(expr);
          continue;
        }
        if (filter.operator == 'containsAll') {
          final expr = _buildContainsAllExpression(filterTable, filter);
          if (expr != null) subquery.where(expr);
          continue;
        }
        if (filter.operator == 'equalsAny') {
          final expr = _buildEqualsAnyExpression(filterTable, filter);
          if (expr != null) subquery.where(expr);
          continue;
        }
        final col = _columnOf(filterTable, filter.field);
        final expr = _filterToExpression(col, filter);
        if (expr != null) subquery.where(expr);
      }
    }

    return (primaryKeyColumn as Expression<String>).isInQuery(subquery);
  }

  /// Builds a lat/lon bounding-box `Expression<bool>` for a 'within' filter
  /// applied inside a cross-table subquery. The subquery can only do the
  /// coarse bounding-box prefilter — exact Haversine refinement requires
  /// reading lat/lon into Dart, which the primary-table queryRawTable path
  /// handles when 'within' is rooted on the primary table itself.
  static Expression<bool>? _buildWithinBoundingBoxExpression(
      TableInfo<Table, Object?> table, SearchFilter filter) {
    if (filter.coordinates == null || filter.value == null) return null;

    final latField = table.$columns.firstWhere(
      (c) => c.$name == 'latitude',
      orElse: () => throw Exception(
          'Latitude column not found in ${table.actualTableName}'),
    );
    final lonField = table.$columns.firstWhere(
      (c) => c.$name == 'longitude',
      orElse: () => throw Exception(
          'Longitude column not found in ${table.actualTableName}'),
    );

    final centerLat = filter.coordinates!.latitude;
    final centerLon = filter.coordinates!.longitude;
    final radiusInKm = (filter.value as num).toDouble();

    const earthRadius = 6371.0;
    const degToRad = math.pi / 180.0;

    // radius / earthRadius is an angle in radians; the stored coordinates
    // are degrees, so convert. Without it a 5 km box was ~87 m across.
    final deltaLat = (radiusInKm / earthRadius) / degToRad;
    final deltaLon =
        (radiusInKm / (earthRadius * math.cos(centerLat * degToRad))) /
            degToRad;

    final minLat = centerLat - deltaLat;
    final maxLat = centerLat + deltaLat;
    final minLon = centerLon - deltaLon;
    final maxLon = centerLon + deltaLon;

    final box = _numericCoordinate(latField).isBetweenValues(minLat, maxLat) &
        _numericCoordinate(lonField).isBetweenValues(minLon, maxLon);
    if (filter.operator != withinOrUnlocatedOperator) return box;
    return box | _unlocatedExpression(latField, lonField);
  }

  /// Whether [operator] is a radius filter: `within`, or
  /// [withinOrUnlocatedOperator], which also keeps rows without coordinates.
  static bool _isWithin(String operator) =>
      operator == 'within' || operator == withinOrUnlocatedOperator;

  /// SQL test for a row with no recorded location: a null coordinate, or the
  /// 0/0 placeholder a record gets when it was saved without a GPS fix.
  static Expression<bool> _unlocatedExpression(
    GeneratedColumn<Object> latField,
    GeneratedColumn<Object> lonField,
  ) {
    final lat = _numericCoordinate(latField);
    final lon = _numericCoordinate(lonField);
    return latField.isNull() |
        lonField.isNull() |
        (lat.equals(0) & lon.equals(0));
  }

  /// Dart counterpart of [_unlocatedExpression] for rows read back.
  static bool _isUnlocated(double? lat, double? lon) =>
      lat == null || lon == null || (lat == 0 && lon == 0);

  /// Builds `(col1 = v OR col2 = v …)` for an `equalsAny` filter applied
  /// inside a cross-table subquery. Mirrors the queryRawTable path's
  /// existing equalsAny handling.
  static Expression<bool>? _buildEqualsAnyExpression(
      TableInfo<Table, Object?> table, SearchFilter filter) {
    if (filter.value == null) return null;
    final columnNames = filter.field
        .split(',')
        .map((f) => camelToSnake(f.trim()))
        .where((f) => f.isNotEmpty)
        .toList();
    if (columnNames.isEmpty) return null;

    Expression<bool>? combined;
    for (final colName in columnNames) {
      final col = table.$columns.firstWhere(
        (c) => c.$name == colName,
        orElse: () => throw Exception(
            'Column $colName not found in ${table.actualTableName}'),
      );
      final clause = col.equals(filter.value);
      combined = combined == null ? clause : combined | clause;
    }
    return combined;
  }

  /// Builds the `containsAll` expression: split the value on whitespace and
  /// require every part to appear (LIKE) in at least one of the
  /// comma-separated columns.
  ///
  /// Example: field='givenName,familyName', value='John Smith' →
  ///   (given_name LIKE %John% OR family_name LIKE %John%) AND
  ///   (given_name LIKE %Smith% OR family_name LIKE %Smith%)
  static Expression<bool>? _buildContainsAllExpression(
      TableInfo<Table, Object?> table, SearchFilter filter) {
    final columnNames = filter.field
        .split(',')
        .map((f) => camelToSnake(f.trim()))
        .where((f) => f.isNotEmpty)
        .toList();
    final parts = filter.value
            ?.toString()
            .trim()
            .split(RegExp(r'\s+'))
            .where((t) => t.isNotEmpty)
            .toList() ??
        const <String>[];
    if (parts.isEmpty || columnNames.isEmpty) return null;

    final columns = columnNames.map((colName) {
      return table.$columns.firstWhere(
        (c) => c.$name == colName,
        orElse: () => throw Exception(
            'Column $colName not found in ${table.actualTableName}'),
      ) as Expression<String>;
    }).toList();

    Expression<bool>? combined;
    for (final part in parts) {
      // Wrap each LIKE with isNotNull so a NULL column contributes FALSE
      // to the OR instead of NULL — otherwise FALSE OR NULL = NULL and the
      // surrounding AND/WHERE drops the row.
      Expression<bool> partClause =
          columns.first.isNotNull() & columns.first.like('%$part%');
      for (var i = 1; i < columns.length; i++) {
        partClause =
            partClause | (columns[i].isNotNull() & columns[i].like('%$part%'));
      }
      combined = combined == null ? partClause : combined & partClause;
    }
    return combined;
  }

  /// Converts a SearchFilter to a Drift `Expression<bool>` for the given
  /// column. Mirrors the operator set handled by `queryRawTable`.
  /// Returns null when the filter resolves to "match everything" (e.g.
  /// `notIn []`). For unambiguous match-none cases (e.g. `in []`) returns
  /// `Constant(false)` so the WHERE clause excludes every row.
  static Expression<bool>? _filterToExpression(
      GeneratedColumn<Object> col, SearchFilter filter) {
    switch (filter.operator) {
      case 'equals':
        return col.equals(filter.value);
      case 'notEqual':
      case 'notEquals':
        return col.equals(filter.value).not();
      case 'contains':
        // Prefix match (LIKE 'val%') so a column index on this field can be
        // used; substring matching defeats the index. Use `matches` when a
        // genuine substring lookup is needed (e.g. searching inside a JSON
        // column like additionalFields).
        return (col as Expression<String>).like('${filter.value}%');
      case 'matches':
        return (col as Expression<String>).like('%${filter.value}%');
      case 'notContains':
        return col.isNull() |
            (col as Expression<String>).like('%${filter.value}%').not();
      case 'isNotNull':
        return col.isNotNull();
      case 'isNull':
        return col.isNull();
      case 'in':
        {
          // `in []` is unambiguous: nothing in the set can match, so the
          // predicate is false. Previously this returned null and collapsed
          // to "no filter", matching every row — a config that filtered
          // by an empty server-fetched ID set silently returned everything.
          final list = _normalizeToList(filter.value);
          if (list.isEmpty) return const Constant<bool>(false);
          if (col is GeneratedColumn<int>) {
            final ints = list
                .map((v) => v is int ? v : int.tryParse(v.toString()))
                .whereType<int>()
                .toList();
            // All inputs unparseable as int → no int row can match.
            if (ints.isEmpty) return const Constant<bool>(false);
            return col.isIn(ints);
          }
          return (col as GeneratedColumn<String>)
              .isIn(list.map((v) => v.toString()).toList());
        }
      case 'notIn':
        {
          // `notIn []` excludes nothing → predicate is true → no filter.
          final list = _normalizeToList(filter.value);
          if (list.isEmpty) return null;
          if (col is GeneratedColumn<int>) {
            final ints = list
                .map((v) => v is int ? v : int.tryParse(v.toString()))
                .whereType<int>()
                .toList();
            // All inputs unparseable as int → exclusion set effectively
            // empty for this column → match-all.
            if (ints.isEmpty) return null;
            return col.isNotIn(ints);
          }
          return (col as GeneratedColumn<String>)
              .isNotIn(list.map((v) => v.toString()).toList());
        }
      case 'notExists':
        {
          // notExists: extract inner values and build IN expression.
          // The subquery-level negation (NOT IN) is handled by
          // buildPrimaryKeySubqueryExpression with negate=true.
          dynamic innerValues;
          if (filter.value is Map) {
            innerValues = (filter.value as Map)['values'] ?? filter.value;
          } else {
            innerValues = filter.value;
          }
          final list = _normalizeToList(innerValues);
          if (list.isEmpty) return null;
          if (col is GeneratedColumn<int>) {
            final ints = list
                .map((v) => v is int ? v : int.tryParse(v.toString()))
                .whereType<int>()
                .toList();
            if (ints.isEmpty) return null;
            return col.isIn(ints);
          }
          return (col as GeneratedColumn<String>)
              .isIn(list.map((v) => v.toString()).toList());
        }
      default:
        throw Exception('Unsupported operator in subquery: ${filter.operator}');
    }
  }

  /// Normalizes a value to a List for 'in' and 'notIn' operators.
  /// Handles cases where a single string is passed instead of a list.
  /// Also trims string values.
  static List<dynamic> _normalizeToList(dynamic value) {
    if (value is List) {
      // Trim string values in the list
      return value.map((v) => v is String ? v.trim() : v).toList();
    } else if (value is String) {
      // Split by comma if it contains commas, otherwise wrap as single-item list
      final trimmed = value.trim();
      if (trimmed.contains(',')) {
        return trimmed
            .split(',')
            .map((v) => v.trim())
            .where((v) => v.isNotEmpty)
            .toList();
      }
      return [trimmed];
    }
    return [value];
  }

  static String camelToSnake(String input) {
    return input.replaceAllMapped(
      RegExp(r'[A-Z]'),
      (match) => '_${match.group(0)!.toLowerCase()}',
    );
  }

  static Map<String, dynamic> snakeToCamelDeep(Map<String, dynamic> input) {
    return input.map((key, value) {
      final newKey = _snakeToCamel(key);
      final newValue = _transformValue(value);
      return MapEntry(newKey, newValue);
    });
  }

  static dynamic _transformValue(dynamic value) {
    if (value is Map<String, dynamic>) {
      return snakeToCamelDeep(value);
    } else if (value is List) {
      return value.map((item) {
        if (item is Map<String, dynamic>) {
          return snakeToCamelDeep(item);
        }
        return item;
      }).toList();
    }
    return value;
  }

  static String _snakeToCamel(String input) {
    // Drop empty segments so adjacent/leading/trailing underscores don't
    // RangeError on `p[0]` and don't produce stray capitalizations.
    final parts = input.split('_').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return input;
    return parts.first +
        parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
  }

  static String buildWhereClauseRaw(List<SearchFilter> filters) {
    return filters.map((filter) {
      final column = camelToSnake(filter.field);
      switch (filter.operator) {
        case 'equals':
          return '$column = ?';
        case 'contains':
        case 'matches':
          return '$column LIKE ?';
        case 'notContains':
          return '($column IS NULL OR $column NOT LIKE ?)';
        case 'isNotNull':
          return '$column IS NOT NULL';
        case 'isNull':
          return '$column IS NULL';
        case 'in':
          final values = _normalizeToList(filter.value);
          if (values.isEmpty) return '1 = 1';
          return '$column IN (${List.filled(values.length, '?').join(', ')})';
        case 'notIn':
          final values = _normalizeToList(filter.value);
          if (values.isEmpty) return '1 = 1';
          return '$column NOT IN (${List.filled(values.length, '?').join(', ')})';
        case 'within':
        case withinOrUnlocatedOperator:
          return '1 = 1';
        case 'notEqual':
        case 'notEquals':
          return '$column != ?';
        case 'equalsAny':
          // Supports OR condition: field contains comma-separated column names
          // Example: field='senderId,receiverId', value='F-123'
          // Generates: (sender_id = ? OR receiver_id = ?)
          final columns = filter.field
              .split(',')
              .map((f) => camelToSnake(f.trim()))
              .where((f) => f.isNotEmpty)
              .toList();
          if (columns.isEmpty) return '1 = 1';
          return '(${columns.map((c) => '$c = ?').join(' OR ')})';
        case 'containsAll':
          // Every whitespace-separated part of the value must be contained
          // in at least one of the comma-separated columns.
          // Example: field='givenName,familyName', value='John Smith'
          // Generates: ((given_name LIKE ? OR family_name LIKE ?) AND
          //            (given_name LIKE ? OR family_name LIKE ?))
          final cols = filter.field
              .split(',')
              .map((f) => camelToSnake(f.trim()))
              .where((f) => f.isNotEmpty)
              .toList();
          final parts = filter.value
                  ?.toString()
                  .trim()
                  .split(RegExp(r'\s+'))
                  .where((t) => t.isNotEmpty)
                  .toList() ??
              const <String>[];
          if (parts.isEmpty || cols.isEmpty) return '1 = 1';
          // ($c IS NOT NULL AND $c LIKE ?) so NULL columns contribute FALSE,
          // not NULL, to the OR — see _buildContainsAllExpression for context.
          final partClauses = parts.map((_) =>
              '(${cols.map((c) => '($c IS NOT NULL AND $c LIKE ?)').join(' OR ')})');
          return '(${partClauses.join(' AND ')})';
        case 'notExists':
          // notExists uses the inner values list for an IN clause.
          // Subquery-level negation (NOT IN) is handled separately.
          dynamic innerVal = filter.value;
          if (innerVal is Map) {
            innerVal = innerVal['values'] ?? innerVal;
          }
          final nValues = _normalizeToList(innerVal);
          if (nValues.isEmpty) return '1 = 1';
          return '$column IN (${List.filled(nValues.length, '?').join(', ')})';
        default:
          throw Exception('Unsupported operator: ${filter.operator}');
      }
    }).join(' AND ');
  }

  static List<Variable> buildWhereArgs(List<SearchFilter> filters) {
    final args = <Variable>[];
    for (final filter in filters) {
      switch (filter.operator) {
        case 'equals':
          args.add(Variable.withString(filter.value.toString()));
          break;
        case 'notEqual':
        case 'notEquals':
          args.add(Variable.withString(filter.value.toString()));
          break;
        case 'contains':
          args.add(Variable.withString('${filter.value}%'));
          break;
        case 'matches':
          args.add(Variable.withString('%${filter.value}%'));
          break;
        case 'notContains':
          args.add(Variable.withString('%${filter.value}%'));
          break;
        case 'in':
        case 'notIn':
          final list = _normalizeToList(filter.value);
          if (list.isNotEmpty) {
            args.addAll(list.map((v) => Variable.withString(v.toString())));
          }
          break;
        case 'equalsAny':
          // Add the same value for each column in the OR condition.
          // Empty entries are stripped to match buildWhereClauseRaw.
          final columnCount = filter.field
              .split(',')
              .map((f) => f.trim())
              .where((f) => f.isNotEmpty)
              .length;
          for (int i = 0; i < columnCount; i++) {
            args.add(Variable.withString(filter.value.toString()));
          }
          break;
        case 'containsAll':
          // One '%part%' arg per (part, column) pair, matching the
          // clause structure built in buildWhereClauseRaw.
          final cols = filter.field
              .split(',')
              .map((f) => f.trim())
              .where((f) => f.isNotEmpty)
              .toList();
          final parts = filter.value
                  ?.toString()
                  .trim()
                  .split(RegExp(r'\s+'))
                  .where((t) => t.isNotEmpty)
                  .toList() ??
              const <String>[];
          for (final part in parts) {
            for (var i = 0; i < cols.length; i++) {
              args.add(Variable.withString('%$part%'));
            }
          }
          break;
        case 'isNotNull':
        case 'isNull':
        case 'within':
        case withinOrUnlocatedOperator:
          break;
        case 'notExists':
          dynamic innerVal = filter.value;
          if (innerVal is Map) {
            innerVal = innerVal['values'] ?? innerVal;
          }
          final nList = _normalizeToList(innerVal);
          if (nList.isNotEmpty) {
            args.addAll(nList.map((v) => Variable.withString(v.toString())));
          }
          break;
        default:
          throw Exception('Unsupported operator: ${filter.operator}');
      }
    }
    return args;
  }

  /// SQLite's bundled engine limits the number of bound parameters per
  /// statement (typically 999 on platforms shipping SQLCipher). When the
  /// resolver/hydration paths produce a wider FK set than this, we transparently
  /// chunk the IN list, run multiple queries, and concatenate results.
  /// Safe only for paths without pagination/count/ordering (resolver hops and
  /// nested hydration). The primary-table path is unaffected.
  static const int _maxInListSize = 500;

  static Future<List<Map<String, dynamic>>> queryRawTable({
    required LocalSqlDataStore sql,
    required String table,
    required List<SearchFilter> filters,
    required List<String> select,
    PaginationParams? pagination,
    bool isPrimaryTable = false,
    void Function(int count)? onCountFetched,
    SearchOrderBy? orderBy,
    List<String>? selectColumns,
    List<Expression<bool>>? extraConstraints,
    bool includeMerged = false,
  }) async {
    // Auto-chunk over-sized IN/notIn lists before the SQL ever gets built.
    // Only safe for queries that don't paginate / count / order — the resolver
    // and hydration paths fit this criterion.
    if (!isPrimaryTable &&
        pagination == null &&
        onCountFetched == null &&
        orderBy == null) {
      final int oversizeIndex = filters.indexWhere((f) =>
          (f.operator == 'in' || f.operator == 'notIn') &&
          _normalizeToList(f.value).length > _maxInListSize);
      if (oversizeIndex >= 0) {
        final big = filters[oversizeIndex];
        final allValues = _normalizeToList(big.value);
        final merged = <Map<String, dynamic>>[];
        for (var i = 0; i < allValues.length; i += _maxInListSize) {
          final end = (i + _maxInListSize <= allValues.length)
              ? i + _maxInListSize
              : allValues.length;
          final chunk = allValues.sublist(i, end);
          final chunkedFilters = List<SearchFilter>.from(filters);
          chunkedFilters[oversizeIndex] = SearchFilter(
            root: big.root,
            field: big.field,
            operator: big.operator,
            value: chunk,
            coordinates: big.coordinates,
          );
          final chunkRows = await queryRawTable(
            sql: sql,
            table: table,
            filters: chunkedFilters,
            select: select,
            isPrimaryTable: false,
            selectColumns: selectColumns,
            includeMerged: includeMerged,
          );
          merged.addAll(chunkRows);
        }
        return merged;
      }
    }

    final dynamicTable = sql.allTables.firstWhere(
      (t) => t.actualTableName == camelToSnake(table),
      orElse: () => throw Exception('Table $table not found'),
    );

    final List<Expression<bool>> whereClauses = [];
    if (extraConstraints != null && extraConstraints.isNotEmpty) {
      whereClauses.addAll(extraConstraints);
    }
    if (!includeMerged) {
      final hideMerged = hideMergedExpression(sql, table);
      if (hideMerged != null) whereClauses.add(hideMerged);
    }

    double? centerLat, centerLon, radiusInKm;
    // Set by a [withinOrUnlocatedOperator] filter: rows with no coordinates
    // survive the radius checks below and sort after located rows.
    var keepUnlocated = false;

    for (final filter in filters.where((f) => f.root == table)) {
      // Handle 'within' filter separately
      if (_isWithin(filter.operator)) {
        if (filter.coordinates == null || filter.value == null) {
          throw Exception(
              "Missing coordinates or radius for 'within' operator");
        }

        // TODO: Avoid hardcoded column names 'latitude' and 'longitude' in future
        final latField = dynamicTable.$columns.firstWhere(
          (c) => c.$name == 'latitude',
          orElse: () => throw Exception('Latitude column not found in $table'),
        );
        final lonField = dynamicTable.$columns.firstWhere(
          (c) => c.$name == 'longitude',
          orElse: () => throw Exception('Longitude column not found in $table'),
        );

        centerLat = filter.coordinates!.latitude;
        centerLon = filter.coordinates!.longitude;
        radiusInKm = (filter.value as num).toDouble();

        const earthRadius = 6371.0;
        const degToRad = math.pi / 180.0;

        // Radians to degrees, as in the bounding box above.
        final deltaLat = (radiusInKm / earthRadius) / degToRad;
        final deltaLon =
            (radiusInKm / (earthRadius * math.cos(centerLat * degToRad))) /
                degToRad;

        final minLat = centerLat - deltaLat;
        final maxLat = centerLat + deltaLat;
        final minLon = centerLon - deltaLon;
        final maxLon = centerLon + deltaLon;

        final latExpr = _numericCoordinate(latField);
        final lonExpr = _numericCoordinate(lonField);

        final boundingBox = latExpr.isBetweenValues(minLat, maxLat) &
            lonExpr.isBetweenValues(minLon, maxLon);

        keepUnlocated = filter.operator == withinOrUnlocatedOperator;
        whereClauses.add(keepUnlocated
            ? boundingBox | _unlocatedExpression(latField, lonField)
            : boundingBox);
        continue;
      }

      // Handle equalsAny operator separately (multiple columns with OR)
      if (filter.operator == 'equalsAny') {
        final columnNames =
            filter.field.split(',').map((f) => camelToSnake(f.trim())).toList();
        final List<Expression<bool>> orClauses = [];

        for (final colName in columnNames) {
          final col = dynamicTable.$columns.firstWhere(
            (c) => c.$name == colName,
            orElse: () =>
                throw Exception('Column $colName not found in $table'),
          );
          orClauses.add(col.equals(filter.value));
        }

        // Combine with OR: (col1 = value OR col2 = value)
        if (orClauses.isNotEmpty) {
          Expression<bool> combined = orClauses.first;
          for (int i = 1; i < orClauses.length; i++) {
            combined = combined | orClauses[i];
          }
          whereClauses.add(combined);
        }
        continue;
      }

      // Handle containsAll: split value on whitespace and require every
      // part to appear (LIKE) in at least one of the comma-separated columns.
      if (filter.operator == 'containsAll') {
        final expr = _buildContainsAllExpression(dynamicTable, filter);
        if (expr != null) whereClauses.add(expr);
        continue;
      }

      final columnName = camelToSnake(filter.field);
      final col = dynamicTable.$columns.firstWhere(
        (c) => c.$name == columnName,
        orElse: () => throw Exception('Column $columnName not found in $table'),
      );

      switch (filter.operator) {
        case 'equals':
          whereClauses.add(col.equals(filter.value));
          break;
        case 'notEqual':
        case 'notEquals':
          whereClauses.add(col.equals(filter.value).not());
          break;
        case 'contains':
          whereClauses
              .add((col as Expression<String>).like('${filter.value}%'));
          break;
        case 'matches':
          whereClauses
              .add((col as Expression<String>).like('%${filter.value}%'));
          break;
        case 'notContains':
          whereClauses.add(col.isNull() |
              (col as Expression<String>).like('%${filter.value}%').not());
          break;
        case 'isNotNull':
          whereClauses.add(col.isNotNull());
          break;
        case 'isNull':
          whereClauses.add(col.isNull());
          break;
        case 'in':
          final list = _normalizeToList(filter.value);
          // `in []` is match-none, not match-all. Push a false predicate so
          // the surrounding AND collapses the result set to empty.
          if (list.isEmpty) {
            whereClauses.add(const Constant<bool>(false));
            break;
          }
          if (col is GeneratedColumn<int>) {
            final ints = list
                .map((v) => v is int ? v : int.tryParse(v.toString()))
                .whereType<int>()
                .toList();
            if (ints.isEmpty) {
              whereClauses.add(const Constant<bool>(false));
            } else {
              whereClauses.add(col.isIn(ints));
            }
          } else if (col is GeneratedColumn<String>) {
            whereClauses.add(col.isIn(list.map((v) => v.toString()).toList()));
          }
          break;
        case 'notIn':
          final list = _normalizeToList(filter.value);
          // `notIn []` excludes nothing → match-all → drop the clause.
          if (list.isEmpty) break;
          if (col is GeneratedColumn<int>) {
            final ints = list
                .map((v) => v is int ? v : int.tryParse(v.toString()))
                .whereType<int>()
                .toList();
            if (ints.isNotEmpty) whereClauses.add(col.isNotIn(ints));
          } else if (col is GeneratedColumn<String>) {
            whereClauses
                .add(col.isNotIn(list.map((v) => v.toString()).toList()));
          }
          break;
        case 'notExists':
          // notExists: extract inner values and build IN clause.
          // Subquery-level negation is handled by buildPrimaryKeySubqueryExpression.
          dynamic innerVal = filter.value;
          if (innerVal is Map) {
            innerVal = innerVal['values'] ?? innerVal;
          }
          final neList = _normalizeToList(innerVal);
          if (neList.isEmpty) break;
          if (col is GeneratedColumn<int>) {
            final ints = neList
                .map((v) => v is int ? v : int.tryParse(v.toString()))
                .whereType<int>()
                .toList();
            if (ints.isNotEmpty) whereClauses.add(col.isIn(ints));
          } else if (col is GeneratedColumn<String>) {
            whereClauses
                .add(col.isIn(neList.map((v) => v.toString()).toList()));
          }
          break;
        default:
          throw Exception('Unsupported operator: ${filter.operator}');
      }
    }

    // Primary count query — built as a Future so it can run in parallel with
    // the data query below rather than serially.
    Future<int>? countFuture;
    Expression<int>? countExpr;
    if (isPrimaryTable && onCountFetched != null) {
      if (centerLat != null && centerLon != null && radiusInKm != null) {
        // Geo path: read lat/lon back into Dart for Haversine post-filter,
        // but route through selectOnly so the full whereClauses (bounding
        // box + any cross-table extraConstraints) are honored — the previous
        // raw-SQL path silently dropped extraConstraints from the count.
        final latCol = _numericCoordinate(
            dynamicTable.$columns.firstWhere((c) => c.$name == 'latitude'));
        final lonCol = _numericCoordinate(
            dynamicTable.$columns.firstWhere((c) => c.$name == 'longitude'));
        final geoQuery = sql.selectOnly(dynamicTable)
          ..addColumns([latCol, lonCol]);
        if (whereClauses.isNotEmpty) {
          geoQuery.where(buildAnd(whereClauses));
        }
        countFuture = () async {
          final rawResults = await geoQuery.get();

          const earthRadius = 6371.0;
          const degToRad = math.pi / 180.0;

          double haversine(double lat1, double lon1, double lat2, double lon2) {
            final dLat = (lat2 - lat1) * degToRad;
            final dLon = (lon2 - lon1) * degToRad;
            final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
                math.cos(lat1 * degToRad) *
                    math.cos(lat2 * degToRad) *
                    math.sin(dLon / 2) *
                    math.sin(dLon / 2);
            final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
            return earthRadius * c;
          }

          return rawResults.where((row) {
            final lat = row.read(latCol);
            final lon = row.read(lonCol);
            if (_isUnlocated(lat, lon)) return keepUnlocated;
            return haversine(centerLat!, centerLon!, lat!, lon!) <= radiusInKm!;
          }).length;
        }();
      } else {
        // Use Drift's selectOnly so the same Expression<bool> whereClauses
        // (including cross-table subquery constraints) apply uniformly to
        // both the data fetch and the count.
        countExpr = countAll();
        final countQuery = sql.selectOnly(dynamicTable)
          ..addColumns([countExpr]);
        if (whereClauses.isNotEmpty) {
          countQuery.where(buildAnd(whereClauses));
        }
        countFuture =
            countQuery.getSingle().then((row) => row.read(countExpr!) ?? 0);
      }
    }

    // Data fetch query.
    // The primary table is already unique by primary key, so DISTINCT only adds
    // a sort/dedupe pass for no gain. Keep it only when the caller can't
    // guarantee uniqueness (i.e. legacy paths that don't project specific
    // columns and aren't the primary table).
    final useDistinct = !isPrimaryTable && selectColumns == null;
    final dataQuery = sql.selectOnly(dynamicTable, distinct: useDistinct);
    if (whereClauses.isNotEmpty) {
      dataQuery.where(buildAnd(whereClauses));
    }

    // Project only requested columns when provided, else fetch all columns.
    final List<GeneratedColumn<Object>> projectedColumns;
    if (selectColumns != null && selectColumns.isNotEmpty) {
      final wantedSnake = selectColumns.map((c) => camelToSnake(c)).toSet();
      projectedColumns = dynamicTable.$columns
          .where((c) => wantedSnake.contains(c.$name))
          .toList();
      if (projectedColumns.isEmpty) {
        // Fallback: avoid an empty SELECT list.
        projectedColumns.addAll(dynamicTable.$columns);
      }
    } else {
      projectedColumns = dynamicTable.$columns.toList();
    }
    dataQuery.addColumns(projectedColumns);

    // Apply ordering if provided
    if (orderBy != null && isPrimaryTable) {
      final SearchOrderBy searchOrder = orderBy;

      final orderingMode = searchOrder.order.toUpperCase() == 'ASC'
          ? OrderingMode.asc
          : OrderingMode.desc;

      Expression<Object>? orderExpression;

      if (searchOrder.field == distanceOrderField) {
        // Nearest-first. Only meaningful alongside a 'within' filter on this
        // table, which is what supplies the centre — and which also means the
        // bounding box is in `whereClauses`, so rows with a null lat/lon are
        // already excluded. Without that they would sort to the very top,
        // since SQLite orders NULLs first ascending.
        if (centerLat != null && centerLon != null) {
          orderExpression = _buildDistanceOrderExpression(
            dynamicTable,
            centerLat,
            centerLon,
            unlocatedLast: keepUnlocated,
          );
        }
        // No centre: leave the query unordered rather than throwing. A
        // distance sort with nothing to measure from is a config mistake,
        // not a reason to fail the whole search.
      } else {
        final orderColumn = camelToSnake(searchOrder.field);
        orderExpression = dynamicTable.$columns.firstWhere(
          (c) => c.$name == orderColumn,
          orElse: () =>
              throw Exception('Order column $orderColumn not found in $table'),
        );
      }

      if (orderExpression != null) {
        dataQuery.orderBy(
          [OrderingTerm(expression: orderExpression, mode: orderingMode)],
        );
      }
    }

    final bool geoActive =
        centerLat != null && centerLon != null && radiusInKm != null;

    // With a radius filter the exact cut runs in Dart after this query, so
    // SQL LIMIT/OFFSET would page the bounding-box rows, not the rows inside
    // the circle: pages come back short, and the next page's SQL offset
    // re-reads rows an earlier page already returned. Page the filtered
    // rows instead (below). The bounding box is a small area — a settlement
    // or ward — so reading all of it is bounded.
    if (pagination != null && isPrimaryTable && !geoActive) {
      dataQuery.limit(pagination.limit, offset: pagination.offset);
    }

    // Drift serializes statements on a single connection, so a "parallel"
    // future actually executes back-to-back. Time count and data separately
    // so we can see which one is the cost.
    int countMs = 0;
    if (countFuture != null) {
      final cs = Stopwatch()..start();
      final total = await countFuture;
      countMs = cs.elapsedMilliseconds;
      onCountFetched!(total);
    }
    // One-shot EXPLAIN QUERY PLAN for the primary-table lookup, so a slow
    // `data=Xms rows=few` log below can be diagnosed as "index used" vs
    // "SCAN". Extracts the direct equality filters on this table (the ones
    // that would use an index); ignores range/OR/subquery constraints.
    if (isPrimaryTable) {
      final filterColumns = filters
          .where((f) =>
              f.root == table &&
              (f.operator == 'equals' || f.operator == 'in'))
          .map((f) => f.field)
          .toList();
      // fire-and-forget so it can't slow the actual query
      unawaited(_logQueryPlan(sql, table, filterColumns));
    }

    final dataSw = Stopwatch()..start();
    final results = await dataQuery.get();
    final dataMs = dataSw.elapsedMilliseconds;
    if (isPrimaryTable) {
      debug.debugPrint(
          '[QueryPerf] $table count=${countMs}ms data=${dataMs}ms rows=${results.length}');
    }

    // Only callers that fetch the full row need additional_fields decoded
    // (entity hydration). Resolver / hydration FK-only queries skip the JSON
    // work entirely.
    final shouldDecodeAdditionalFields = selectColumns == null;
    final modelNameCamel = _snakeToCamel(table);

    // Map result rows
    List<Map<String, dynamic>> rows = results.map((row) {
      final rowMap = {
        for (final column in projectedColumns)
          column.$name: column is GeneratedColumnWithTypeConverter
              ? row.readWithConverter(column)
              : row.read(column),
      };

      rowMap['modelName'] = modelNameCamel;

      if (shouldDecodeAdditionalFields &&
          rowMap.containsKey('additional_fields')) {
        final raw = rowMap['additional_fields'];
        if (raw is String && raw.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is Map<String, dynamic>) {
              rowMap['additional_fields'] = decoded;
            }
          } catch (e) {}
        }
      }

      return rowMap;
    }).toList();

    // Final filtering using actual haversine distance
    if (centerLat != null && centerLon != null && radiusInKm != null) {
      const earthRadius = 6371.0;
      const degToRad = math.pi / 180.0;

      double haversine(double lat1, double lon1, double lat2, double lon2) {
        final dLat = (lat2 - lat1) * degToRad;
        final dLon = (lon2 - lon1) * degToRad;
        final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
            math.cos(lat1 * degToRad) *
                math.cos(lat2 * degToRad) *
                math.sin(dLon / 2) *
                math.sin(dLon / 2);
        final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
        return earthRadius * c;
      }

      rows = rows.where((row) {
        final lat = _coordinateToDouble(row['latitude']);
        final lon = _coordinateToDouble(row['longitude']);
        if (_isUnlocated(lat, lon)) return keepUnlocated;
        return haversine(centerLat!, centerLon!, lat!, lon!) <= radiusInKm!;
      }).toList();

      // Page the rows inside the radius (SQL paging was skipped above).
      if (pagination != null && isPrimaryTable) {
        rows = rows
            .skip(pagination.offset)
            .take(pagination.limit)
            .toList();
      }
    }

    return rows;
  }

  /// A lat/lon column as a numeric SQL expression, whatever its declared
  /// type.
  ///
  /// Most tables store coordinates as REAL (`address`, `household`), but some
  /// store them as TEXT (`user_action`). Text can't be compared or ordered
  /// numerically — '9.5' sorts after '10.2' — and casting the column object
  /// straight to `Expression<double>` throws, because `GeneratedColumn<String>`
  /// is not one. Route the text case through a SQL CAST instead.
  static Expression<double> _numericCoordinate(GeneratedColumn<Object> column) {
    final Expression<Object> expression = column;
    if (expression is Expression<double>) return expression;
    return expression.cast<double>();
  }

  /// Reads a coordinate out of a result row, tolerating both storage types.
  static double? _coordinateToDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Squared planar distance from (centreLat, centreLon), as a SQL
  /// expression — for ordering only, never for display.
  ///
  /// Sorting by this gives the same order as a true Haversine distance at
  /// the scale this is used (a settlement or ward), because the two are
  /// monotonic in each other over small spans. Using it instead of the real
  /// thing keeps the sort inside SQLite: Haversine needs trig, which isn't
  /// available there unless the build enables math functions, and the
  /// alternative — pulling every row in the bounding box into Dart to sort
  /// it — means decrypting those pages through SQLCipher on every search.
  ///
  /// Longitude degrees shrink towards the poles, so the longitude term is
  /// scaled by cos(latitude). One cosine at the centre is accurate enough
  /// across a span this small. The square root is skipped because it does
  /// not change the ordering.
  ///
  /// With [unlocatedLast] (a [withinOrUnlocatedOperator] search), rows with
  /// no recorded location get a distance larger than any real one, so they
  /// follow every located row instead of sorting first (NULL) or by their
  /// distance from 0/0.
  static Expression<double> _buildDistanceOrderExpression(
    TableInfo<Table, Object?> table,
    double centerLat,
    double centerLon, {
    bool unlocatedLast = false,
  }) {
    final latField = table.$columns.firstWhere(
      (c) => c.$name == 'latitude',
      orElse: () => throw Exception(
          'Latitude column not found in ${table.actualTableName}'),
    );
    final lonField = table.$columns.firstWhere(
      (c) => c.$name == 'longitude',
      orElse: () => throw Exception(
          'Longitude column not found in ${table.actualTableName}'),
    );
    final latExpr = _numericCoordinate(latField);
    final lonExpr = _numericCoordinate(lonField);

    const degToRad = math.pi / 180.0;
    final lonScale = math.cos(centerLat * degToRad);

    final dLat = latExpr - Variable<double>(centerLat);
    final dLon =
        (lonExpr - Variable<double>(centerLon)) * Variable<double>(lonScale);

    final distance = dLat * dLat + dLon * dLon;
    if (!unlocatedLast) return distance;

    // Squared degrees: any real distance is far below this.
    const unlocatedDistance = 1e12;
    return CaseWhenExpression<double>(
      cases: [
        CaseWhen(
          _unlocatedExpression(latField, lonField),
          then: const Constant<double>(unlocatedDistance),
        ),
      ],
      orElse: distance,
    );
  }
}
