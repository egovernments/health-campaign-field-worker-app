import 'package:digit_data_model/data_model.dart';
import 'package:digit_flow_builder/utils/utils.dart';
import 'package:flutter/widgets.dart';

/// User roles the widgets check (values as in the app's RolesType).
enum RolesType {
  warehouseManager('WAREHOUSE_MANAGER'),
  distributor('DISTRIBUTOR'),
  communityDistributor('COMMUNITY_DISTRIBUTOR');

  final String code;

  const RolesType(this.code);

  String toValue() => code;
}

/// A role of the signed-in user.
class UserRole {
  final String code;
  final String? name;

  const UserRole(this.code, this.name);
}

/// The signed-in user and selected project, from [FlowBuilderSingleton],
/// which both the field worker app and the preview fill in at sign-in.
/// Same names as the app's context extensions, so the widget code reads the
/// same.
extension HcmWidgetContext on BuildContext {
  ProjectModel get selectedProject {
    final project = FlowBuilderSingleton().selectedProject;
    if (project == null) throw StateError('No project is selected');
    return project;
  }

  ProjectTypeModel? get selectedProjectType =>
      FlowBuilderSingleton().selectedProject?.additionalDetails?.projectType ??
      FlowBuilderSingleton().projectType;

  String get projectId => selectedProject.id;

  /// The project type's beneficiary type (as the app's context.beneficiaryType).
  BeneficiaryType get beneficiaryType {
    final type = selectedProjectType?.beneficiaryType ??
        FlowBuilderSingleton().beneficiaryType;
    if (type == null) throw StateError('No beneficiary type is selected');
    return type;
  }

  /// "01", "02", ... one per cycle of the project type.
  List<String> get cycles {
    final count = selectedProjectType?.cycles?.length ?? 0;
    return [for (var i = 1; i <= count; i++) '0$i'];
  }

  String get loggedInUserUuid => FlowBuilderSingleton().loggedInUserUuid ?? '';

  List<UserRole> get loggedInUserRoles => [
        for (final role in FlowBuilderSingleton().userRoles ?? const [])
          if (role['code'] != null)
            UserRole('${role['code']}', role['name']?.toString()),
      ];
}
