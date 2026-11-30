import 'package:digit_data_model/data_model.dart';

class DataConverterSingleton {
  static final DataConverterSingleton _instance =
      DataConverterSingleton._internal();

  factory DataConverterSingleton() => _instance;

  DataConverterSingleton._internal();

  static DataConverterSingleton get instance => _instance;

  DynamicEntityModelListener? _dynamicEntityModelListener;

  void setData({
    required DynamicEntityModelListener dynamicEntityModelListener,
  }) {
    _dynamicEntityModelListener = dynamicEntityModelListener;
  }

  DynamicEntityModelListener? get dynamicEntityModelListener =>
      _dynamicEntityModelListener;
}

typedef ModelFactory = EntityModel Function(Map<String, dynamic> json);

class DynamicEntityModelListener {
  /// Override or extend this method in a subclass
  Map<String, ModelFactory> get modelFactoryRegistry => {};

  /// Returns a model using the factory map
  EntityModel? dynamicEntityModelFromJson(
      String modelName, Map<String, dynamic> map) {
    final factory = modelFactoryRegistry[modelName];
    if (factory == null) return null;

    return factory(map);
  }
}

/// The type name of [entity], as the transformer configs write it
/// ("HouseholdModel", "IndividualModel", ...).
///
/// Uses `is` checks: `runtimeType.toString()` returns shortened names in
/// minified web builds (and with --obfuscate), so lookups by name would fail.
/// Same list as digit_flow_builder's getEntityTypeName.
String entityTypeName(EntityModel entity) {
  if (entity is HouseholdModel) return 'HouseholdModel';
  if (entity is IndividualModel) return 'IndividualModel';
  if (entity is HouseholdMemberModel) return 'HouseholdMemberModel';
  if (entity is ProjectBeneficiaryModel) return 'ProjectBeneficiaryModel';
  if (entity is TaskModel) return 'TaskModel';
  if (entity is ProjectFacilityModel) return 'ProjectFacilityModel';
  if (entity is ProductVariantModel) return 'ProductVariantModel';
  if (entity is StockModel) return 'StockModel';
  if (entity is PgrServiceModel) return 'PgrServiceModel';
  if (entity is StockReconciliationModel) return 'StockReconciliationModel';
  if (entity is ReferralModel) return 'ReferralModel';
  if (entity is IdentifierModel) return 'IdentifierModel';
  if (entity is AddressModel) return 'AddressModel';
  if (entity is SideEffectModel) return 'SideEffectModel';
  if (entity is FacilityModel) return 'FacilityModel';
  if (entity is ProjectTypeModel) return 'ProjectTypeModel';
  if (entity is PgrComplaintModel) return 'PgrComplaintModel';
  if (entity is PgrAddressModel) return 'PgrAddressModel';
  return entity.runtimeType.toString();
}
