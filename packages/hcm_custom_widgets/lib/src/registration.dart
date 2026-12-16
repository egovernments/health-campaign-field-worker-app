import 'package:digit_flow_builder/blocs/flow_crud_bloc.dart';
import 'package:digit_flow_builder/custom_component_registry.dart';

import 'h_f_referral/evaluation_facility.dart';
import 'h_f_referral/project_cycles.dart';
import 'inventory/custom_facility_widgets.dart';
import 'inventory/custom_product_selection_card.dart';
import 'local_data_dropdown/local_data_dropdown.dart';
import 'polio_group_vaccination/age_band_dropdown.dart';
import 'resource_card/custom_resource_card.dart';
import 'stock_reconciliation/stock_reconciliation_card.dart';

/// Registers the custom form components with the flow builder, under the
/// names the form configs use (resourceCard, productdetail, ...). Call once
/// at start-up, in the field worker app and in the browser preview.
void registerHcmCustomComponents() {
  CustomComponentRegistry().registerBuilder(
    'resourceCard',
    (context, stateAccessor) {
      final beneficiaryDetails =
          stateAccessor.getPageData('beneficiaryDetails');

      if (beneficiaryDetails != null) {
        // DELIVERY flow
        return ResourceCard(
          stateData: beneficiaryDetails,
          pageSchema: stateAccessor.currentPageName ?? 'DELIVERY',
        );
      }

      // REDOSE flow — eligibleProductVariants are pre-computed by
      // EligibilityNavigationExecutor and passed as nav params
      final currentPage = stateAccessor.currentPageName ?? 'REDOSE';
      final navParams =
          FlowCrudStateRegistry().getNavigationParams(currentPage);

      // Read eligible product variants from nav params
      // (set by CHECK_ELIGIBILITY_AND_NAVIGATE executor)
      final eligibleProductVariants = navParams?['eligibleProductVariants'];

      List<Map<String, dynamic>> matchingCriteria;
      if (eligibleProductVariants is List) {
        matchingCriteria = eligibleProductVariants
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } else {
        matchingCriteria = [];
      }

      final computedState = FlowCrudState(
        stateWrapper: [
          {'eligibleProductVariants': matchingCriteria}
        ],
      );

      return ResourceCard(
        stateData: computedState,
        pageSchema: currentPage,
      );
    },
  );

  CustomComponentRegistry().registerBuilder(
    'evaluationFacility',
    (context, stateAccessor) {
      // Build your component with access to all this data
      return const EvaluationKeyDropDown(
          schemaName: "REFERRAL_CREATE",
          formControlName: "evaluationFacility");
    },
  );

  CustomComponentRegistry().registerBuilder(
    'healthFacility',
    (context, stateAccessor) {
      // Build your component with access to all this data
      return const EvaluationKeyDropDown(
          schemaName: "REFER_BENEFICIARY", formControlName: "healthFacility");
    },
  );

  // AEFI form dropdowns whose options come from the local database; the
  // data source is configured on each field (conditions.localDataSource).
  for (final fieldName in const ['aefiLocationName', 'aefiVaccine']) {
    CustomComponentRegistry().registerBuilder(
      fieldName,
      (context, stateAccessor) {
        return LocalDataDropdown(
          schemaName: 'AEFI_CREATE',
          formControlName: fieldName,
        );
      },
    );
  }
  // Site picker of Manage Stock's "Record AEFI Forms and Kits" form.
  CustomComponentRegistry().registerBuilder(
    'aefiStockLocationName',
    (context, stateAccessor) {
      return const LocalDataDropdown(
        schemaName: 'aefiFormsAndKits',
        formControlName: 'aefiStockLocationName',
      );
    },
  );

  CustomComponentRegistry().registerBuilder(
    'referralCycle',
    (context, stateAccessor) {
      // Build your component with access to all this data
      return const CycleDropDown();
    },
  );
  // Polio group-vaccination age band: options derived from the active
  // cycle's delivery doseCriteria.condition (e.g. `age >= 0 && age < 12`
  // -> "0-11 months"). schemaName is the current form's schemaKey, set by
  // screen_builder, so ADD_TRANSIT_CHILD and ADD_CLF_CHILD share this one
  // registration.
  CustomComponentRegistry().registerBuilder(
    'ageBand',
    (context, stateAccessor) {
      return AgeBandDropDown(
        schemaName: stateAccessor.currentPageName,
        formControlName: 'ageBand',
      );
    },
  );
  CustomComponentRegistry().registerBuilder(
    'facilityToWhich',
    (context, stateAccessor) {
      final stockData = stateAccessor.getPageData('manageStock');

      // Use stateAccessor.currentPageName which is set by the screen builder
      // to the active form's schemaKey (e.g., 'RECORDSTOCK' or 'RECORDLESSEXCESS')
      final schemaName = stateAccessor.currentPageName;

      return FacilityCard(
        stateData: stockData,
        schemaName: schemaName,
        formKey: 'facilityToWhich',
        dependantFormKey: 'teamCode',
      );
    },
  );
  CustomComponentRegistry().registerBuilder(
    'facilityFromWhich',
    (context, stateAccessor) {
      final stockData = stateAccessor.getPageData('manageStock');

      // Use stateAccessor.currentPageName for the active form's schemaKey
      final schemaName = stateAccessor.currentPageName;

      return FacilityCard(
        stateData: stockData,
        schemaName: schemaName,
        formKey: 'facilityFromWhich',
        dependantFormKey: 'deliveryTeam',
      );
    },
  );
  CustomComponentRegistry().registerBuilder(
    'productdetail',
    (context, stateAccessor) {
      // Access data from any page in the flow
      final stockData = stateAccessor.getPageData('manageStock');

      // Build your component with access to all this data
      return ProductSelectionCard(
        stateData: stockData,
        pageSchema: 'RECORDSTOCK',
      );
    },
  );
  CustomComponentRegistry().registerBuilder(
    'productVariant',
    (context, stateAccessor) {
      final stockData = stateAccessor.getPageData('manageStock');

      return ProductSelectionCard(
        stateData: stockData,
        pageSchema: 'RECORDLESSEXCESS',
        formKey: 'productVariant',
      );
    },
  );
  CustomComponentRegistry().registerBuilder(
    'stockReconciliationCard',
    (context, stateAccessor) {
      // Access data from stock reconciliation page
      final reconciliationData = stateAccessor.getPageData('stockRecon');

      // Build stock reconciliation component with facility, product, and metrics
      return StockReconciliationCard(
        stateData: reconciliationData,
        pageSchema: 'stockReconciliationDetails',
      );
    },
  );
}
