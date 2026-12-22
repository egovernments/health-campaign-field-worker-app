import 'dart:convert';

import 'package:digit_data_model/data_model.dart';
import 'package:flutter/foundation.dart';

import 'local_store/secure_store/secure_store.dart';

/// An edit of this phone that HCM did not save, because another person or
/// service changed the same record first.
class RefusedEdit {
  final DataModelType type;
  final String ref;

  /// The child, if the record names the child. A dose names only the enrolment.
  final String? childRef;
  final String? enrolmentRef;
  final String userUuid;

  const RefusedEdit({
    required this.type,
    required this.ref,
    required this.userUuid,
    this.childRef,
    this.enrolmentRef,
  });

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'ref': ref,
        'child': childRef,
        'enrolment': enrolmentRef,
        'user': userUuid,
      };

  static RefusedEdit? fromJson(Map<String, dynamic> json) {
    final type = DataModelType.values.asNameMap()[json['type']];
    if (type == null) return null;
    return RefusedEdit(
      type: type,
      ref: json['ref'] as String,
      userUuid: json['user'] as String,
      childRef: json['child'] as String?,
      enrolmentRef: json['enrolment'] as String?,
    );
  }
}

/// HCM accepts an edit only if the phone has the current version of the record.
/// HCM answers before this check, so the phone sees the result only when it
/// reads the record again: the version is higher, but the edit time is not ours.
///
/// If the version did not change, HCM did not save the edit yet. That is not
/// a refusal.
bool isRefusedEdit({
  required int? sentVersion,
  required int? sentTime,
  required int? serverVersion,
  required int? serverTime,
}) {
  if (sentVersion == null ||
      sentTime == null ||
      serverVersion == null ||
      serverTime == null) {
    return false;
  }
  return serverVersion > sentVersion && serverTime != sentTime;
}

/// Compares the sent edits with the records that HCM has now.
List<RefusedEdit> findRefusedEdits(
  List<OpLogEntry<EntityModel>> sent,
  List<EntityModel> server,
) {
  final latest = <String, OpLogEntry<EntityModel>>{};
  for (final entry in sent) {
    if (entry.operation != DataOperation.update) continue;
    final ref = _refs(entry.entity)?.ref;
    if (ref == null) continue;
    final other = latest[ref];
    if (other == null || entry.createdAt.isAfter(other.createdAt)) {
      latest[ref] = entry;
    }
  }

  final byRef = {
    for (final record in server)
      if (_refs(record) != null) _refs(record)!.ref: record,
  };

  return [
    for (final MapEntry(key: ref, value: entry) in latest.entries)
      if (byRef[ref] != null &&
          isRefusedEdit(
            sentVersion: entry.rowVersion,
            sentTime: entry.entity.clientAuditDetails?.lastModifiedTime,
            serverVersion: _refs(byRef[ref]!)!.version,
            serverTime: byRef[ref]!.clientAuditDetails?.lastModifiedTime,
          ))
        RefusedEdit(
          type: entry.type,
          ref: ref,
          childRef: _refs(entry.entity)!.child,
          enrolmentRef: _refs(entry.entity)!.enrolment,
          userUuid: entry.createdBy,
        ),
  ];
}

typedef _Refs = ({String ref, int? version, String? child, String? enrolment});

/// Null for a record that a worker does not edit in the beneficiary flows.
_Refs? _refs(EntityModel e) => switch (e) {
      IndividualModel() => (
          ref: e.clientReferenceId,
          version: e.rowVersion,
          child: e.clientReferenceId,
          enrolment: null,
        ),
      HouseholdModel() => (
          ref: e.clientReferenceId,
          version: e.rowVersion,
          child: null,
          enrolment: null,
        ),
      HouseholdMemberModel() => (
          ref: e.clientReferenceId,
          version: e.rowVersion,
          child: e.individualClientReferenceId,
          enrolment: null,
        ),
      ProjectBeneficiaryModel() => (
          ref: e.clientReferenceId,
          version: e.rowVersion,
          child: e.beneficiaryClientReferenceId,
          enrolment: null,
        ),
      TaskModel() => (
          ref: e.clientReferenceId,
          version: e.rowVersion,
          child: null,
          enrolment: e.projectBeneficiaryClientReferenceId,
        ),
      _ => null,
    };

/// Keeps the refused edits until the worker has seen them. The secure store is
/// used because the background sync runs in another isolate.
class RefusedEditStore {
  static const _key = LocalSecureStore.refusedEditsKey;
  static const _max = 50;

  static Future<List<RefusedEdit>> read() async {
    try {
      final text = await LocalSecureStore.instance.storage.read(key: _key);
      if (text == null) return [];
      return (jsonDecode(text) as List)
          .map((e) => RefusedEdit.fromJson(Map<String, dynamic>.from(e as Map)))
          .nonNulls
          .toList();
    } catch (e) {
      debugPrint('RefusedEditStore: read failed: ${e.runtimeType}');
      return [];
    }
  }

  static Future<void> add(List<RefusedEdit> edits) async {
    if (edits.isEmpty) return;
    final byRef = {
      for (final e in [...await read(), ...edits]) e.ref: e,
    };
    await _write(byRef.values.toList().reversed.take(_max).toList());
  }

  static Future<void> clear(String userUuid) async =>
      _write((await read()).where((e) => e.userUuid != userUuid).toList());

  static Future<void> _write(List<RefusedEdit> edits) =>
      LocalSecureStore.instance.storage
          .write(key: _key, value: jsonEncode(edits));
}
