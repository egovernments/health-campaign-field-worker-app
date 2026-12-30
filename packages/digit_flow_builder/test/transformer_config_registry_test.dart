import 'package:digit_flow_builder/data/transformer_config_registry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => TransformerConfigRegistry.setConfig(const {}));

  test('is not loaded and finds nothing before a config is set', () {
    expect(TransformerConfigRegistry.isLoaded, isFalse);
    expect(TransformerConfigRegistry.getByName('stock'), isNull);
  });

  test('finds an entry by name; unknown and null names return null', () {
    TransformerConfigRegistry.setConfig({
      'stock': <String, dynamic>{'fallbackModel': 'StockModel'},
    });
    expect(TransformerConfigRegistry.isLoaded, isTrue);
    expect(TransformerConfigRegistry.getByName('stock')?['fallbackModel'],
        'StockModel');
    expect(TransformerConfigRegistry.getByName('other'), isNull);
    expect(TransformerConfigRegistry.getByName(null), isNull);
  });

  test('a new config replaces all earlier entries', () {
    TransformerConfigRegistry.setConfig({'old': <String, dynamic>{}});
    TransformerConfigRegistry.setConfig({'new': <String, dynamic>{}});
    expect(TransformerConfigRegistry.configs.keys, ['new']);
  });
}
