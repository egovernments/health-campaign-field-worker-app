import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:isar/isar.dart';
import 'package:survey_form/models/entities/service.dart';
import 'package:digit_data_model/models/entities/hf_referral.dart';
import 'package:sync_service/blocs/sync/sync.dart';
import 'package:sync_service/data/sync_service.dart';
import 'package:sync_service/utils/utils.dart';

import '../../data/refused_edits.dart';
import '../../data/village_refresh.dart';
import '../../models/downsync/downsync.dart';
import '../../router/app_router.dart';
import '../../utils/environment_config.dart';
import '../../utils/extensions/extensions.dart';
import '../../utils/i18_key_constants.dart' as i18;
import '../localized.dart';

/// Tells the worker when the list of children is old, and when HCM did not save
/// an edit. After a sync it also gets the new changes of the selected villages.
class ListStatusCards extends LocalizedStatefulWidget {
  const ListStatusCards({super.key, super.appLocalizations});

  @override
  State<ListStatusCards> createState() => _ListStatusCardsState();
}

class _ListStatusCardsState extends LocalizedState<ListStatusCards> {
  static const _maxNames = 3;

  bool _isOld = false;
  bool _isRefreshing = false;
  int _refusedCount = 0;
  List<String> _refusedNames = [];

  @override
  void initState() {
    super.initState();
    _update();
  }

  /// Shows the state of the phone first, because the refresh needs network.
  Future<void> _update() async {
    await _check();
    if (!mounted) return;
    await _refreshVillages();
    if (mounted) await _check();
  }

  List<String> get _villages => context
      .read<BoundaryBloc>()
      .state
      .allSelectedLastLevelBoundaries
      .map((b) => b.code)
      .nonNulls
      .toList();

  Future<List<DownsyncModel>> _stateOf(String village) async => context
      .read<LocalRepository<DownsyncModel, DownsyncSearchModel>>()
      .search(DownsyncSearchModel(locality: village));

  Future<void> _check() async {
    final user = context.loggedInUserUuid;
    final cycle = context.selectedCycle;
    final downloads = <int?>[];
    for (final village in _villages) {
      final state = await _stateOf(village);
      if (!mounted) return;
      downloads.add(state.firstOrNull?.lastSyncedTime);
    }
    final refused =
        (await RefusedEditStore.read()).where((e) => e.userUuid == user).toList();
    if (!mounted) return;
    final names = await _namesOf(refused);
    if (!mounted) return;
    setState(() {
      _isOld = isListFromEarlierCycle(cycle: cycle, lastDownloads: downloads);
      _refusedCount = refused.length;
      _refusedNames = names;
    });
  }

  Future<List<String>> _namesOf(List<RefusedEdit> edits) async {
    if (edits.isEmpty) return [];
    final enrolments = context.read<
        LocalRepository<ProjectBeneficiaryModel,
            ProjectBeneficiarySearchModel>>();
    final people =
        context.read<LocalRepository<IndividualModel, IndividualSearchModel>>();
    final members = context.read<
        LocalRepository<HouseholdMemberModel, HouseholdMemberSearchModel>>();
    final children = {for (final e in edits) e.childRef}.nonNulls.toSet();
    final doses = {for (final e in edits) e.enrolmentRef}.nonNulls.toList();
    if (doses.isNotEmpty) {
      final found = await enrolments
          .search(ProjectBeneficiarySearchModel(clientReferenceId: doses));
      children
          .addAll(found.map((e) => e.beneficiaryClientReferenceId).nonNulls);
    }
    for (final edit in edits) {
      if (edit.type != DataModelType.household) continue;
      final found = await members.search(HouseholdMemberSearchModel(
        householdClientReferenceId: [edit.ref],
        isHeadOfHousehold: true,
      ));
      children.addAll(found.map((e) => e.individualClientReferenceId).nonNulls);
    }
    if (children.isEmpty) return [];
    final found = await people
        .search(IndividualSearchModel(clientReferenceId: children.toList()));
    return found
        .map((p) => [p.name?.givenName, p.name?.familyName]
            .nonNulls
            .where((n) => n.isNotEmpty)
            .join(' '))
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList();
  }

  /// The lock keeps the background sync away while the records are written.
  Future<void> _refreshVillages() async {
    if (_isRefreshing || !VillageRefresh.isDue(DateTime.now())) return;
    final villages = _villages;
    final project = context.selectedProject.id;
    final user = context.loggedInUserUuid;
    final isar = context.read<Isar>();
    final remote =
        context.read<RemoteRepository<DownsyncModel, DownsyncSearchModel>>();
    final states =
        context.read<LocalRepository<DownsyncModel, DownsyncSearchModel>>();
    final repositories = <LocalRepository>[
      context.read<LocalRepository<IndividualModel, IndividualSearchModel>>(),
      context.read<LocalRepository<HouseholdModel, HouseholdSearchModel>>(),
      context.read<
          LocalRepository<HouseholdMemberModel, HouseholdMemberSearchModel>>(),
      context.read<
          LocalRepository<ProjectBeneficiaryModel,
              ProjectBeneficiarySearchModel>>(),
      context.read<LocalRepository<TaskModel, TaskSearchModel>>(),
      context.read<LocalRepository<SideEffectModel, SideEffectSearchModel>>(),
      context.read<LocalRepository<ReferralModel, ReferralSearchModel>>(),
      context.read<LocalRepository<HFReferralModel, HFReferralSearchModel>>(),
      context.read<LocalRepository<ServiceModel, ServiceSearchModel>>(),
    ];
    final mapper = SyncServiceSingleton().entityMapper;
    if (villages.isEmpty || mapper == null) return;

    _isRefreshing = true;
    if (!await SyncLock.tryAcquire()) {
      _isRefreshing = false;
      return;
    }
    try {
      await VillageRefresh(
        download: (query) async {
          await SyncLock.refresh();
          return remote.downSync(query);
        },
        stateOf: (village) async =>
            states.search(DownsyncSearchModel(locality: village)),
        saveState: (state) async => states.update(state),
        writeRecords: (page) async =>
            mapper.writeToEntityDB(page, repositories),
        hasUnsentEdits: () async =>
            mapper.getSyncCount(await isar.opLogs
                .filter()
                .createdByEqualTo(user)
                .group((q) =>
                    q.syncedUpEqualTo(false).or().syncedDownEqualTo(false))
                .findAll()) >
            0,
      ).run(
        villages: villages,
        projectId: project,
        tenantId: envConfig.variables.tenantId,
        now: DateTime.now,
      );
    } finally {
      await SyncLock.release();
      _isRefreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SyncBloc, SyncState>(
      listener: (context, state) {
        if (state is SyncPendingState) _update();
      },
      child: Column(children: [
        if (_isOld)
          _card(
            title: i18.home.oldListTitle,
            description: localizations.translate(i18.home.oldListDescription),
            button: i18.home.oldListButton,
            onPressed: () =>
                context.router.replaceAll([BoundarySelectionRoute()]),
          ),
        if (_refusedCount > 0)
          _card(
            title: i18.home.refusedEditTitle,
            description: _refusedText(),
            button: i18.home.refusedEditButton,
            onPressed: () async {
              await RefusedEditStore.clear(context.loggedInUserUuid);
              if (mounted) await _check();
            },
          ),
      ]),
    );
  }

  String _refusedText() {
    final names = _refusedNames.take(_maxNames).join(', ');
    final more = _refusedNames.length - _maxNames;
    return [
      localizations
          .translate(i18.home.refusedEditDescription)
          .replaceAll('{}', '$_refusedCount'),
      if (names.isNotEmpty) more > 0 ? '$names (+$more).' : '$names.',
      localizations.translate(i18.home.refusedEditAction),
    ].join(' ');
  }

  Widget _card({
    required String title,
    required String description,
    required String button,
    required VoidCallback onPressed,
  }) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(spacer2, 0, spacer2, spacer2),
        child: InfoCard(
          type: InfoType.warning,
          title: localizations.translate(title),
          capitalizedLetter: false,
          description: description,
          additionalWidgets: [
            DigitButton(
              label: localizations.translate(button),
              capitalizeLetters: false,
              onPressed: onPressed,
              type: DigitButtonType.secondary,
              size: DigitButtonSize.medium,
            ),
          ],
        ),
      );
}
