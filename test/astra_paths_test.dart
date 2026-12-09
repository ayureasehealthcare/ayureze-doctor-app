import 'package:doctro/services/astra_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('latest intake (astra-fill/patient/{id}/latest)', () {
    test('the record itself, a list (newest first) or wrapped', () {
      final rec = {'primary_complaint': 'Headache', 'duration': '3 days'};
      expect(latestIntakeFrom(rec), rec);
      expect(latestIntakeFrom([rec, {'primary_complaint': 'older'}]), rec);
      expect(latestIntakeFrom({'success': true, 'data': rec}), rec);
      expect(latestIntakeFrom({'record': [rec]}), rec);
    });

    test('nothing, a status answer or junk is "no intake"', () {
      expect(latestIntakeFrom(null), isEmpty);
      expect(latestIntakeFrom([]), isEmpty);
      expect(latestIntakeFrom('oops'), isEmpty);
      expect(latestIntakeFrom({'message': 'No intake found'}), isEmpty);
      expect(latestIntakeFrom({'success': false, 'detail': 'x'}), isEmpty);
    });
  });

  group('medicine search (shopify/products/search/{name})', () {
    test('an available mapping is the product, then its alternatives', () {
      final out = productsFromSearch({
        'medicine_name': 'Triphala',
        'shopify_variant_id': '4411',
        'shopify_product_title': 'Triphala Churna 100g',
        'is_available': true,
        'suggested_alternatives': [
          {'title': 'Triphala Tablets', 'id': '4412'}
        ],
      });
      expect(out, hasLength(2));
      expect((out[0] as Map)['medicine_name'], 'Triphala Churna 100g');
      expect((out[0] as Map)['shopify_variant_id'], '4411');
      expect((out[1] as Map)['title'], 'Triphala Tablets');
    });

    test('an unavailable mapping offers only alternatives', () {
      expect(
          productsFromSearch({
            'medicine_name': 'Unknown',
            'shopify_variant_id': null,
            'is_available': false,
            'suggested_alternatives': null,
          }),
          isEmpty);
    });

    test('a list or {products} answer is taken as it is', () {
      expect(productsFromSearch([{'title': 'A'}]), hasLength(1));
      expect(
          productsFromSearch({
            'products': [{'title': 'A'}, {'title': 'B'}]
          }),
          hasLength(2));
      expect(productsFromSearch('x'), isEmpty);
    });
  });
}
