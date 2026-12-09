import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants.dart';
import '../models/models.dart';

class ApiService {
  static const Duration requestTimeout = Duration(seconds: 20);
  static const Duration uploadTimeout = Duration(seconds: 45);

  static SupabaseClient get _db => Supabase.instance.client;

  static Map<String, String> buildHeaders([String? token]) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${AppConstants.publicAnonKey}',
    };
    if (token != null && token.isNotEmpty) {
      h['X-User-Token'] = token;
    }
    return h;
  }

  static Map<String, dynamic> parseResponse(
    http.Response res, {
    String fallbackError = 'Permintaan gagal',
  }) {
    Map<String, dynamic>? data;
    final trimmedBody = res.body.trim();
    if (trimmedBody.isNotEmpty) {
      try {
        final decoded = jsonDecode(trimmedBody);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } on FormatException {
        if (res.statusCode >= 200 && res.statusCode < 300) {
          throw Exception('Respons server tidak valid.');
        }
      }
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final serverMessage = data?['error']?.toString().trim();
      if (serverMessage != null && serverMessage.isNotEmpty) {
        throw Exception(serverMessage);
      }
      throw Exception('$fallbackError (HTTP ${res.statusCode})');
    }

    return data ?? <String, dynamic>{};
  }

  static Map<String, dynamic> _mapProduct(Map<String, dynamic> row) {
    return {
      'id': row['id'].toString(),
      'name': (row['name'] ?? '').toString(),
      'price': (row['price'] as num?)?.toInt() ?? 0,
      'category': (row['category'] ?? 'lainnya').toString(),
      'condition': (row['condition'] ?? 'Baik').toString(),
      'description': (row['description'] ?? '').toString(),
      'stock': (row['stock'] as num?)?.toInt() ?? 1,
      'imageUrls': List<String>.from(row['image_urls'] ?? const []),
      'location': (row['location'] ?? '').toString(),
      'sellerId': (row['seller_id'] ?? 'seller-${row['seller_name']}').toString(),
      'sellerName': (row['seller_name'] ?? 'Penjual LoopKos').toString(),
      'sellerPhone': row['seller_phone']?.toString(),
      'sellerCampus': (row['seller_campus'] ?? '').toString(),
      'sellerVerified': row['seller_verified'] == true,
      'rating': (row['rating'] as num?)?.toDouble() ?? 4.8,
      'reviews': (row['reviews_count'] as num?)?.toInt() ?? 0,
      'status': (row['status'] ?? 'available').toString(),
      'createdAt': row['created_at']?.toString(),
    };
  }

  static Map<String, dynamic> _mapBundle(Map<String, dynamic> row) {
    return {
      'id': row['id'].toString(),
      'name': (row['name'] ?? '').toString(),
      'totalPrice': (row['total_price'] as num?)?.toInt() ?? 0,
      'discount': (row['discount'] as num?)?.toInt() ?? 0,
      'items': List<Map<String, dynamic>>.from(
        (row['items'] as List? ?? const []).map((e) => Map<String, dynamic>.from(e)),
      ),
      'imageUrls': List<String>.from(row['image_urls'] ?? const []),
      'location': (row['location'] ?? '').toString(),
      'sellerId': (row['seller_id'] ?? 'seller-${row['seller_name']}').toString(),
      'sellerName': (row['seller_name'] ?? 'Penjual LoopKos').toString(),
      'sellerPhone': row['seller_phone']?.toString(),
      'sellerCampus': (row['seller_campus'] ?? '').toString(),
      'status': (row['status'] ?? 'available').toString(),
    };
  }

  static Map<String, dynamic> _mapOrder(Map<String, dynamic> row) {
    return {
      'id': row['id'].toString(),
      'buyerId': row['buyer_id']?.toString(),
      'buyerName': (row['buyer_name'] ?? 'Pembeli').toString(),
      'sellerId': row['seller_id']?.toString(),
      'sellerName': (row['seller_name'] ?? 'Penjual').toString(),
      'sellerPhone': row['seller_phone']?.toString(),
      'sellerBankName': row['seller_bank_name']?.toString(),
      'sellerBankAccount': row['seller_bank_account']?.toString(),
      'items': List<Map<String, dynamic>>.from(
        (row['items'] as List? ?? const []).map((e) => Map<String, dynamic>.from(e)),
      ),
      'subtotal': (row['subtotal'] as num?)?.toInt() ?? 0,
      'deliveryMethod': (row['delivery_method'] ?? 'pickup').toString(),
      'courierName': (row['courier_name'] ?? 'Ambil Sendiri (Pickup)').toString(),
      'deliveryAddress': (row['delivery_address'] ?? '').toString(),
      'deliveryFee': (row['delivery_fee'] as num?)?.toInt() ?? 0,
      'voucherCode': row['voucher_code']?.toString(),
      'voucherDiscount': (row['voucher_discount'] as num?)?.toInt() ?? 0,
      'totalPrice': (row['total_price'] as num?)?.toInt() ?? 0,
      'paymentMethod': (row['payment_method'] ?? 'ewallet_qris').toString(),
      'paymentGatewayRef': row['payment_gateway_ref']?.toString(),
      'paymentProofUrl': row['payment_proof_url']?.toString(),
      'trackingNumber': row['tracking_number']?.toString(),
      'status': (row['status'] ?? 'pending_payment').toString(),
      'rejectionReason': row['rejection_reason']?.toString(),
      'notes': (row['notes'] ?? '').toString(),
      'createdAt': row['created_at']?.toString(),
    };
  }

  static bool _isUuid(String? value) {
    if (value == null) return false;
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value.trim());
  }

  // --- Auth / Profile ---
  static Future<Map<String, dynamic>> registerUser({
    required String email,
    required String password,
    required String name,
    required String campus,
    String? phone,
  }) async {
    final res = await _db.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'name': name.trim(),
        'campus': campus,
        'phone': (phone != null && phone.isNotEmpty) ? phone.trim() : null,
      },
    );
    if (res.user == null) {
      throw Exception('Registrasi gagal. Coba lagi.');
    }
    return {'user': res.user!.id};
  }

  static Future<Map<String, dynamic>> getProfile(String token) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw Exception('Sesi tidak ditemukan.');
    final row = await _db
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle()
        .timeout(requestTimeout);
    if (row == null) throw Exception('Profil belum tersedia.');
    return {'profile': Map<String, dynamic>.from(row)};
  }

  static Future<Map<String, dynamic>> updateProfile(
    String token,
    Map<String, dynamic> updates,
  ) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw Exception('Sesi tidak ditemukan.');
    final payload = <String, dynamic>{};
    if (updates.containsKey('name')) payload['name'] = updates['name'];
    if (updates.containsKey('campus')) payload['campus'] = updates['campus'];
    if (updates.containsKey('phone')) payload['phone'] = updates['phone'];
    if (updates.containsKey('bank_name')) payload['bank_name'] = updates['bank_name'];
    if (updates.containsKey('bank_account')) payload['bank_account'] = updates['bank_account'];
    if (updates.containsKey('bankName')) payload['bank_name'] = updates['bankName'];
    if (updates.containsKey('bankAccount')) payload['bank_account'] = updates['bankAccount'];

    final row = await _db
        .from('profiles')
        .update(payload)
        .eq('id', uid)
        .select()
        .single()
        .timeout(requestTimeout);
    return {'profile': Map<String, dynamic>.from(row)};
  }

  static Future<Map<String, dynamic>?> getSellerPaymentInfo(
    String? sellerId,
  ) async {
    if (!_isUuid(sellerId)) return null;
    try {
      final row = await _db
          .from('profiles')
          .select('name, phone, bank_name, bank_account')
          .eq('id', sellerId!)
          .maybeSingle()
          .timeout(requestTimeout);
      if (row == null) return null;
      return Map<String, dynamic>.from(row);
    } catch (_) {
      return null;
    }
  }

  // --- Products ---
  static Future<List<Map<String, dynamic>>> getProducts({
    String? category,
    String? search,
    String? sellerId,
    String? campus,
  }) async {
    var query = _db.from('products').select().eq('status', 'available');
    if (category != null && category.isNotEmpty) {
      query = query.eq('category', category);
    }
    if (campus != null && campus.isNotEmpty) {
      query = query.eq('seller_campus', campus);
    }
    if (sellerId != null && _isUuid(sellerId)) {
      query = query.eq('seller_id', sellerId);
    }
    if (search != null && search.trim().isNotEmpty) {
      query = query.ilike('name', '%${search.trim()}%');
    }
    final rows = await query
        .order('created_at', ascending: false)
        .timeout(requestTimeout);
    return List<Map<String, dynamic>>.from(rows).map(_mapProduct).toList();
  }

  static Future<Map<String, dynamic>> getProduct(String id) async {
    final row = await _db
        .from('products')
        .select()
        .eq('id', id)
        .single()
        .timeout(requestTimeout);
    return _mapProduct(Map<String, dynamic>.from(row));
  }

  static Future<Map<String, dynamic>> createProduct(
    String token,
    Map<String, dynamic> payload,
  ) async {
    final user = _db.auth.currentUser;
    final profile = user != null
        ? await _db.from('profiles').select().eq('id', user.id).maybeSingle()
        : null;
    final row = await _db
        .from('products')
        .insert({
          'name': payload['name'],
          'price': payload['price'] ?? 0,
          'category': payload['category'] ?? 'lainnya',
          'condition': payload['condition'] ?? 'Baik',
          'description': payload['description'] ?? '',
          'stock': payload['stock'] ?? 1,
          'image_urls': List<String>.from(payload['imageUrls'] ?? const []),
          'location': payload['location'] ?? '',
          'seller_id': user?.id,
          'seller_name': profile?['name'] ?? user?.email?.split('@').first ?? 'Penjual',
          'seller_phone': (payload['sellerPhone']?.toString().isNotEmpty ?? false)
              ? payload['sellerPhone']
              : profile?['phone'],
          'seller_campus': profile?['campus'] ?? 'Institut Teknologi Sepuluh Nopember',
          'seller_verified': true,
          'status': 'available',
        })
        .select()
        .single()
        .timeout(requestTimeout);
    return _mapProduct(Map<String, dynamic>.from(row));
  }

  static Future<void> updateProductStock(String id, int newStock) async {
    await _db
        .from('products')
        .update({'stock': newStock < 0 ? 0 : newStock})
        .eq('id', id)
        .timeout(requestTimeout);
  }

  static Future<void> deleteProduct(String token, String id) async {
    await _db.from('products').delete().eq('id', id).timeout(requestTimeout);
  }

  // --- Bundles ---
  static Future<List<Map<String, dynamic>>> getBundles() async {
    final rows = await _db
        .from('bundles')
        .select()
        .eq('status', 'available')
        .order('created_at', ascending: false)
        .timeout(requestTimeout);
    return List<Map<String, dynamic>>.from(rows).map(_mapBundle).toList();
  }

  static Future<Map<String, dynamic>> createBundle(
    String token,
    Map<String, dynamic> payload,
  ) async {
    final user = _db.auth.currentUser;
    final profile = user != null
        ? await _db.from('profiles').select().eq('id', user.id).maybeSingle()
        : null;
    final row = await _db
        .from('bundles')
        .insert({
          'name': payload['name'],
          'total_price': payload['totalPrice'] ?? 0,
          'discount': payload['discount'] ?? 0,
          'items': payload['items'] ?? const [],
          'image_urls': List<String>.from(payload['imageUrls'] ?? const []),
          'location': payload['location'] ?? '',
          'seller_id': user?.id,
          'seller_name': profile?['name'] ?? 'Penjual',
          'seller_phone': (payload['sellerPhone']?.toString().isNotEmpty ?? false)
              ? payload['sellerPhone']
              : profile?['phone'],
          'seller_campus': profile?['campus'] ?? 'Institut Teknologi Sepuluh Nopember',
          'status': 'available',
        })
        .select()
        .single()
        .timeout(requestTimeout);
    return _mapBundle(Map<String, dynamic>.from(row));
  }

  // --- Transactions / Orders ---
  static Future<List<Map<String, dynamic>>> getTransactions(
    String token, {
    String role = 'buyer',
  }) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return [];
    final col = role == 'seller' ? 'seller_id' : 'buyer_id';
    final rows = await _db
        .from('orders')
        .select()
        .eq(col, uid)
        .order('created_at', ascending: false)
        .timeout(requestTimeout);
    return List<Map<String, dynamic>>.from(rows).map(_mapOrder).toList();
  }

  static Future<List<Map<String, dynamic>>> getAllOrders() async {
    final rows = await _db
        .from('orders')
        .select()
        .order('created_at', ascending: false)
        .timeout(requestTimeout);
    return List<Map<String, dynamic>>.from(rows).map(_mapOrder).toList();
  }

  static Future<Map<String, dynamic>> createTransaction(
    String token,
    Map<String, dynamic> payload,
  ) async {
    final user = _db.auth.currentUser;
    final orderId = 'LPK-${DateTime.now().millisecondsSinceEpoch % 100000000}';
    final sellerIdRaw = payload['sellerId']?.toString();
    final row = await _db
        .from('orders')
        .insert({
          'id': orderId,
          'buyer_id': user?.id,
          'buyer_name': payload['buyerName'] ??
              user?.userMetadata?['name'] ??
              user?.email?.split('@').first ??
              'Pembeli',
          'seller_id': _isUuid(sellerIdRaw) ? sellerIdRaw : null,
          'seller_name': payload['sellerName'] ?? 'Penjual',
          'seller_phone': payload['sellerPhone'],
          'items': payload['items'] ?? const [],
          'subtotal': payload['subtotal'] ?? payload['totalPrice'] ?? 0,
          'delivery_method': payload['deliveryMethod'] ?? 'pickup',
          'courier_name': payload['courierName'] ?? 'Ambil Sendiri (Pickup)',
          'delivery_address': payload['deliveryAddress'] ?? '',
          'delivery_fee': payload['deliveryFee'] ?? 0,
          'voucher_code': (payload['voucherCode']?.toString().isNotEmpty ?? false)
              ? payload['voucherCode']
              : null,
          'voucher_discount': payload['voucherDiscount'] ?? 0,
          'total_price': payload['totalPrice'] ?? 0,
          'payment_method': payload['paymentMethod'] ?? 'ewallet_qris',
          'payment_gateway_ref': payload['paymentGatewayRef'],
          'status': payload['status'] ?? 'pending_payment',
          'notes': payload['notes'] ?? '',
        })
        .select()
        .single()
        .timeout(requestTimeout);
    return _mapOrder(Map<String, dynamic>.from(row));
  }

  static Future<Map<String, dynamic>> updateTransaction(
    String token,
    String id,
    Map<String, dynamic> payload,
  ) async {
    final updateMap = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (payload.containsKey('status')) updateMap['status'] = payload['status'];
    if (payload.containsKey('paymentProofUrl')) {
      updateMap['payment_proof_url'] = payload['paymentProofUrl'];
    }
    if (payload.containsKey('paymentGatewayRef')) {
      updateMap['payment_gateway_ref'] = payload['paymentGatewayRef'];
    }
    if (payload.containsKey('trackingNumber')) {
      updateMap['tracking_number'] = payload['trackingNumber'];
    }
    if (payload.containsKey('courierName')) {
      updateMap['courier_name'] = payload['courierName'];
    }
    if (payload.containsKey('rejectionReason')) {
      updateMap['rejection_reason'] = payload['rejectionReason'];
    }

    final row = await _db
        .from('orders')
        .update(updateMap)
        .eq('id', id)
        .select()
        .single()
        .timeout(requestTimeout);
    return _mapOrder(Map<String, dynamic>.from(row));
  }

  // --- Reviews ---
  static Future<List<ReviewModel>> getReviews(String productId) async {
    if (!_isUuid(productId)) return [];
    final rows = await _db
        .from('reviews')
        .select()
        .eq('product_id', productId)
        .order('created_at', ascending: false)
        .timeout(requestTimeout);
    return List<Map<String, dynamic>>.from(rows).map((r) {
      final created = (r['created_at'] ?? '').toString();
      final dateStr = created.length >= 10 ? created.substring(0, 10) : 'Baru saja';
      return ReviewModel(
        id: r['id'].toString(),
        userName: (r['user_name'] ?? 'Pembeli').toString(),
        rating: (r['rating'] as num?)?.toDouble() ?? 5.0,
        comment: (r['comment'] ?? '').toString(),
        date: dateStr,
      );
    }).toList();
  }

  static Future<void> createReview({
    required String productId,
    required String userName,
    required double rating,
    required String comment,
  }) async {
    if (!_isUuid(productId)) return;
    await _db.from('reviews').insert({
      'product_id': productId,
      'user_id': _db.auth.currentUser?.id,
      'user_name': userName,
      'rating': rating,
      'comment': comment,
    }).timeout(requestTimeout);
  }

  // --- Return Requests ---
  static Future<List<ReturnRequestModel>> getReturnRequests() async {
    final rows = await _db
        .from('return_requests')
        .select()
        .order('created_at', ascending: false)
        .timeout(requestTimeout);
    return List<Map<String, dynamic>>.from(rows).map((r) {
      final created = (r['created_at'] ?? '').toString();
      return ReturnRequestModel(
        id: r['id'].toString(),
        transactionId: (r['order_id'] ?? '').toString(),
        buyerName: (r['buyer_name'] ?? 'Pembeli').toString(),
        itemSummary: (r['item_summary'] ?? '').toString(),
        reason: (r['reason'] ?? '').toString(),
        notes: (r['notes'] ?? '').toString(),
        status: (r['status'] ?? 'pending').toString(),
        createdAt: created.length >= 10 ? created.substring(0, 10) : '',
      );
    }).toList();
  }

  static Future<void> createReturnRequest({
    required String id,
    required String orderId,
    required String buyerName,
    required String itemSummary,
    required String reason,
    required String notes,
  }) async {
    await _db.from('return_requests').insert({
      'id': id,
      'order_id': orderId,
      'buyer_id': _db.auth.currentUser?.id,
      'buyer_name': buyerName,
      'item_summary': itemSummary,
      'reason': reason,
      'notes': notes,
      'status': 'pending',
    }).timeout(requestTimeout);
  }

  static Future<void> updateReturnRequestStatus(String id, String status) async {
    await _db
        .from('return_requests')
        .update({'status': status})
        .eq('id', id)
        .timeout(requestTimeout);
  }

  // --- Wishlists ---
  static Future<Set<String>> getWishlistIds() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return {};
    final rows = await _db
        .from('wishlists')
        .select('product_id')
        .eq('user_id', uid)
        .timeout(requestTimeout);
    return List<Map<String, dynamic>>.from(rows)
        .map((r) => r['product_id'].toString())
        .toSet();
  }

  static Future<void> setWishlist(String productId, bool add) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null || !_isUuid(productId)) return;
    if (add) {
      await _db.from('wishlists').upsert({
        'user_id': uid,
        'product_id': productId,
      }).timeout(requestTimeout);
    } else {
      await _db
          .from('wishlists')
          .delete()
          .eq('user_id', uid)
          .eq('product_id', productId)
          .timeout(requestTimeout);
    }
  }

  // --- Analytics ---
  static Future<int> incrementPageViews() async {
    final res = await _db.rpc('increment_page_views').timeout(requestTimeout);
    return (res as num?)?.toInt() ?? 148;
  }

  static Future<int> getPageViews() async {
    final row = await _db
        .from('site_analytics')
        .select('page_views')
        .eq('id', 1)
        .maybeSingle()
        .timeout(requestTimeout);
    return (row?['page_views'] as num?)?.toInt() ?? 148;
  }

  // --- Upload to Supabase Storage (cross-platform: Web & Mobile) ---
  static Future<Map<String, dynamic>> uploadFile(
    String token,
    XFile file, {
    String bucket = 'images',
  }) async {
    final storageBucket =
        bucket == 'proofs' ? 'loopkos-proofs' : 'loopkos-images';
    final bytes = await file.readAsBytes();
    final ext = file.name.contains('.') ? file.name.split('.').last : 'jpg';
    final uid = _db.auth.currentUser?.id ?? 'anon';
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _db.storage.from(storageBucket).uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        ).timeout(uploadTimeout);

    final publicUrl = _db.storage.from(storageBucket).getPublicUrl(path);
    return {'url': publicUrl, 'path': path};
  }
}
