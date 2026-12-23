import 'package:digit_crud_bloc/digit_crud_bloc.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_flow_builder/action_handler/action_config.dart';
import 'package:digit_flow_builder/action_handler/action_handler.dart';
import 'package:digit_flow_builder/action_handler/executors/action_executor.dart';
import 'package:digit_flow_builder/utils/utils.dart';
import 'package:digit_ui_components/widgets/molecules/show_pop_up.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../widgets/registration/similar_children_popup.dart';

/// CHECK_SIMILAR_CHILD runs between FETCH_TRANSFORMER_CONFIG and
/// UPDATE_IDENTIFIER_STATUS when a child is registered. It must not run in an
/// edit.
///
/// If the phone already has a similar child in the same village, it asks the
/// worker. The worker can open that child, and then nothing is saved. Or the
/// worker says that the child is new, and the save continues.
///
/// The save also continues if the check fails. This step never blocks a
/// registration.
class CheckSimilarChildExecutor extends ActionExecutor {
  @override
  bool canHandle(String actionType) => actionType == 'CHECK_SIMILAR_CHILD';

  @override
  Future<Map<String, dynamic>> execute(
    ActionConfig action,
    BuildContext context,
    Map<String, dynamic> contextData,
  ) async {
    final List<SimilarChild> similar;
    try {
      similar = await _find(context.read<LocalSqlDataStore>(),
          contextData['entities'] as List<dynamic>? ?? const []);
    } catch (e) {
      debugPrint('CHECK_SIMILAR_CHILD: not checked: ${e.runtimeType}');
      return contextData;
    }
    if (similar.isEmpty || !context.mounted) return contextData;

    final chosen = await showCustomPopup(
      context: context,
      barrierDismissible: false,
      builder: (popupContext) => SimilarChildrenPopup(
        children: similar,
        onChosen: (child) =>
            Navigator.of(popupContext, rootNavigator: true).pop(child),
      ),
    );
    if (chosen is! SimilarChild || !context.mounted) return contextData;

    await ActionHandler.execute(
      ActionConfig(action: 'NAVIGATION', actionType: 'NAVIGATION', properties: {
        'name': action.properties['page'] as String? ?? 'householdOverview',
        'type': 'TEMPLATE',
        'navigationMode': 'popUntilAndPush',
        'popUntilPageName':
            action.properties['popUntilPageName'] as String? ??
                'searchBeneficiary',
        'data': [
          {'key': 'HouseholdClientReferenceId', 'value': chosen.householdRef},
        ],
      }),
      context,
      // Without the new records: nothing of them is saved or shown.
      {...contextData}..remove('entities'),
    );
    return {...contextData, ActionHandler.stopKey: true};
  }

  Future<List<SimilarChild>> _find(
    LocalSqlDataStore sql,
    List<dynamic> entities,
  ) async {
    final session = FlowBuilderSingleton();
    final project = session.selectedProject?.id;
    if (project == null) return const [];
    final homes = entities.whereType<HouseholdModel>();

    final found = <SimilarChild>[];
    for (final person in entities.whereType<IndividualModel>()) {
      final village = person.address?.firstOrNull?.locality?.code ??
          homes.firstOrNull?.address?.locality?.code ??
          session.boundary?.code;
      if (village == null) continue;
      found.addAll(await findSimilarChildren(
        sql,
        projectId: project,
        locality: village,
        gender: person.gender,
        birthDate: person.dateOfBirth,
        name: [person.name?.givenName, person.name?.familyName]
            .nonNulls
            .join(' '),
        today: DateTime.now(),
      ));
    }
    return found;
  }
}
