import 'package:flutter_test/flutter_test.dart';
import 'package:loopkos_flutter/models/models.dart';

void main() {
  group('AuthUser', () {
    test('fromJson parses complete payload and round-trips via toJson', () {
      final json = {
        'id': 'u-101',
        'name': 'Narendra Prima',
        'email': 'narendra@kampus.ac.id',
        'campus': 'Institut Teknologi Sepuluh Nopember',
        'phone': '08123456789',
        'bank_account': '1234567890',
        'bank_name': 'BCA (Bank Central Asia)',
        'verified': true,
        'rating': 4.9,
        'total_sales': 5,
        'total_purchases': 3,
        'joinedAt': '2026-11-01T00:00:00Z',
      };

      final user = AuthUser.fromJson(json);
      expect(user.id, 'u-101');
      expect(user.name, 'Narendra Prima');
      expect(user.verified, isTrue);
      expect(user.rating, 4.9);
      expect(user.totalSales, 5);
      expect(user.totalPurchases, 3);
      expect(user.toJson(), json);
    });

    test('fromJson handles missing optional fields and created_at fallback', () {
      final user = AuthUser.fromJson({
        'id': 'u-102',
        'name': 'Azhar',
        'email': 'azhar@kampus.ac.id',
        'campus': 'Universitas Airlangga',
        'rating': 4,
        'created_at': '2026-11-20T08:00:00Z',
      });

      expect(user.phone, isNull);
      expect(user.bankAccount, isNull);
      expect(user.verified, isFalse);
      expect(user.rating, 4.0);
      expect(user.totalSales, 0);
      expect(user.totalPurchases, 0);
      expect(user.joinedAt, '2026-11-20T08:00:00Z');
    });

    test('copyWith updates selected fields while preserving others', () {
      final user = AuthUser(
        id: 'u-103',
        name: 'Mario',
        email: 'mario@kampus.ac.id',
        campus: 'Universitas Indonesia',
        joinedAt: '2026-11-01T00:00:00Z',
      );

      final updated = user.copyWith(
        name: 'Mario Bimawan',
        phone: '081299998888',
        bankName: 'Bank Mandiri',
      );

      expect(updated.id, user.id);
      expect(updated.email, user.email);
      expect(updated.name, 'Mario Bimawan');
      expect(updated.phone, '081299998888');
      expect(updated.bankName, 'Bank Mandiri');
      expect(updated.campus, 'Universitas Indonesia');
    });
  });

  group('CartItem', () {
    test('effectivePrice clamps excessive and negative discounts safely', () {
      final normal = CartItem(
        id: 'c1',
        name: 'Meja Lipat',
        price: 200000,
        discount: 25000,
        category: 'furnitur',
        imageUrls: const [],
        sellerId: 's1',
        sellerName: 'Penjual A',
        condition: 'Baik',
        location: 'Surabaya',
      );
      expect(normal.effectivePrice, 175000);

      final overDiscounted = CartItem(
        id: 'c2',
        name: 'Paket Hemat',
        price: 100000,
        discount: 150000,
        category: 'bundle',
        imageUrls: const [],
        sellerId: 's1',
        sellerName: 'Penjual A',
        condition: 'Bundle',
        location: 'Surabaya',
        isBundle: true,
      );
      expect(overDiscounted.effectivePrice, 0);

      final negativeDiscount = CartItem(
        id: 'c3',
        name: 'Lampu Belajar',
        price: 80000,
        discount: -10000,
        category: 'elektronik',
        imageUrls: const [],
        sellerId: 's1',
        sellerName: 'Penjual A',
        condition: 'Seperti Baru',
        location: 'Surabaya',
      );
      expect(negativeDiscount.effectivePrice, 80000);
    });
  });

  group('ReviewModel', () {
    test('stores review properties cleanly', () {
      const review = ReviewModel(
        id: 'rev-1',
        userName: 'Aliyah',
        rating: 4.8,
        comment: 'Kondisi barang sesuai foto dan cepat respon.',
        date: '3 hari lalu',
      );
      expect(review.id, 'rev-1');
      expect(review.rating, 4.8);
      expect(review.comment, contains('sesuai foto'));
    });
  });
}
