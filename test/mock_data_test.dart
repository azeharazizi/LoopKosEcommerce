import 'package:flutter_test/flutter_test.dart';
import 'package:loopkos_flutter/core/constants.dart';
import 'package:loopkos_flutter/models/mock_data.dart';

void main() {
  test('MockData.products covers every category defined in AppConstants', () {
    final productCategories = MockData.products
        .map((product) => product['category']?.toString())
        .whereType<String>()
        .toSet();

    for (final cat in AppConstants.categories) {
      final id = cat['id']!;
      expect(
        productCategories.contains(id),
        isTrue,
        reason: 'Kategori "$id" harus memiliki minimal 1 produk fallback di MockData.',
      );
    }
  });

  test('MockData.products have unique IDs and positive prices', () {
    final ids = <String>{};
    for (final product in MockData.products) {
      final id = product['id'].toString();
      expect(ids.add(id), isTrue, reason: 'Duplicate product id: $id');
      expect((product['price'] as num) > 0, isTrue);
      expect((product['name'] as String).trim().isNotEmpty, isTrue);
    }
  });

  test('MockData.bundles have valid items and non-excessive discounts', () {
    for (final bundle in MockData.bundles) {
      final totalPrice = (bundle['totalPrice'] as num).toInt();
      final discount = (bundle['discount'] as num).toInt();
      final items = bundle['items'] as List;

      expect(totalPrice > 0, isTrue);
      expect(discount >= 0 && discount <= totalPrice, isTrue);
      expect(items.isNotEmpty, isTrue);
    }
  });

  test('MockData.reviews have ratings within valid 1.0 to 5.0 range', () {
    expect(MockData.reviews.isNotEmpty, isTrue);
    for (final review in MockData.reviews) {
      expect(review.rating >= 1.0 && review.rating <= 5.0, isTrue);
      expect(review.comment.trim().isNotEmpty, isTrue);
    }
  });
}
