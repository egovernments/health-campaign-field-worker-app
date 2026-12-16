// Localisation keys the widgets use (same values as the app's
// utils/i18_key_constants.dart).
const common = Common();
const stockReconciliationMetrics = StockReconciliationMetrics();

class Common {
  const Common();

  String get coreCommonCancel => 'CORE_COMMON_CANCEL';
  String get coreCommonDelete => 'CORE_COMMON_DELETE';
  String get coreCommonQuantityDistributed => 'CORE_COMMON_QUANTITY_DISTRIBUTED';
  String get coreCommonResource => 'CORE_COMMON_RESOURCE';
  String get coreCommonDeleteResource => 'CORE_COMMON_DELETE_RESOURCE';
  String get coreCommonAddResource => 'CORE_COMMON_ADD_RESOURCE';
  String get coreCommonDeleteResourceConfirmation =>
      'CORE_COMMON_DELETE_RESOURCE_CONFIRMATION';
  String get noOptionsAvailable => 'NO_OPTIONS_AVAILABLE';
}

class StockReconciliationMetrics {
  const StockReconciliationMetrics();

  String get stockMetrics => 'STOCK_METRICS';
  String get dateOfReconciliation => 'STOCK_RECONCILIATION_DATE';
  String get stockReceived => 'STOCK_RECONCILIATION_STOCK_RECEIVED';
  String get stockIssued => 'STOCK_RECONCILIATION_STOCK_ISSUED';
  String get stockReturned => 'STOCK_RECONCILIATION_STOCK_RETURNED';
  String get stockLost => 'STOCK_RECONCILIATION_STOCK_LOST';
  String get stockDamaged => 'STOCK_RECONCILIATION_STOCK_DAMAGED';
  String get stockExcess => 'STOCK_RECONCILIATION_STOCK_EXCESS';
  String get stockLess => 'STOCK_RECONCILIATION_STOCK_LESS';
  String get stockOnHand => 'STOCK_RECONCILIATION_STOCK_ON_HAND';
}
