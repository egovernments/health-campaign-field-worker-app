import 'package:digit_data_model/data_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_campaign_field_worker_app/data/refused_edits.dart';

ProjectBeneficiaryModel enrolment({required int version, required int editedAt}) =>
    ProjectBeneficiaryModel(
      clientReferenceId: 'enrolment-1',
      beneficiaryClientReferenceId: 'child-1',
      dateOfRegistration: 1,
      rowVersion: version,
      clientAuditDetails: ClientAuditDetails(
        createdBy: 'worker',
        createdTime: 1,
        lastModifiedTime: editedAt,
      ),
    );

OpLogEntry<EntityModel> sent(
  EntityModel entity, {
  required int version,
  int at = 1,
  DataOperation operation = DataOperation.update,
}) =>
    OpLogEntry<EntityModel>(
      entity,
      operation,
      createdAt: DateTime.fromMillisecondsSinceEpoch(at),
      createdBy: 'worker',
      type: DataModelType.projectBeneficiary,
      rowVersion: version,
    );

void main() {
  final edit = sent(enrolment(version: 1, editedAt: 500), version: 1);

  test('an edit that HCM saved is not refused', () {
    expect(
      findRefusedEdits([edit], [enrolment(version: 2, editedAt: 500)]),
      isEmpty,
    );
  });

  test('an edit that HCM saved and dedupe changed later is not refused', () {
    // A merge raises the version and keeps the edit time of the worker.
    expect(
      findRefusedEdits([edit], [enrolment(version: 3, editedAt: 500)]),
      isEmpty,
    );
  });

  test('an edit that HCM did not save yet is not refused', () {
    expect(
      findRefusedEdits([edit], [enrolment(version: 1, editedAt: 1)]),
      isEmpty,
    );
  });

  test('an edit of an old version is refused', () {
    final refused =
        findRefusedEdits([edit], [enrolment(version: 2, editedAt: 1)]);
    expect(refused.single.ref, 'enrolment-1');
    expect(refused.single.childRef, 'child-1');
    expect(refused.single.userUuid, 'worker');
  });

  test('only the last of two edits counts', () {
    final second =
        sent(enrolment(version: 2, editedAt: 900), version: 2, at: 2);
    expect(
      findRefusedEdits(
          [second, edit], [enrolment(version: 3, editedAt: 900)]),
      isEmpty,
    );
  });

  test('a new record is not an edit', () {
    final create = sent(enrolment(version: 1, editedAt: 500),
        version: 1, operation: DataOperation.create);
    expect(
      findRefusedEdits([create], [enrolment(version: 2, editedAt: 1)]),
      isEmpty,
    );
  });

  test('the stored form keeps all values', () {
    final refused =
        findRefusedEdits([edit], [enrolment(version: 2, editedAt: 1)]).single;
    expect(RefusedEdit.fromJson(refused.toJson())!.toJson(), refused.toJson());
  });
}
