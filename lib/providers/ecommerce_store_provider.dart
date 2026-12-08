import 'package:flutter/foundation.dart';
import '../core/theme.dart';
import '../models/mock_data.dart';
import '../models/models.dart';

/// Holds E-Commerce features layered cleanly on top of the existing Supabase
/// backend: Wishlist, Active Reviews, Voucher Engine, Logistics/Resi,
/// Payment Gateway Sandbox metadata, Return Requests, Admin Stock Control,
/// and Live Analytics (Traffic, Conversion Rate, AOV).
class EcommerceStoreProvider extends ChangeNotifier {
  final Set<String> _wishlistIds = {'1', '11'};
  final Map<String, List<ReviewModel>> _reviewsByProduct = {};
  final Map<String, int> _stockOverrides = {};
  final Map<String, Map<String, dynamic>> _txMetaById = {};
  final List<Map<String, dynamic>> _localTransactions = [];
  final List<ReturnRequestModel> _returnRequests = [];

  // Theme mode (default: dark mode)
  bool _isLightMode = false;
  bool get isLightMode => _isLightMode;

  void setLightMode(bool value) {
    if (_isLightMode == value) return;
    _isLightMode = value;
    AppColors.isLight = value;
    notifyListeners();
  }

  void toggleThemeMode() => setLightMode(!_isLightMode);

  // Analytics counters (seeded with realistic pilot baseline + live increments)
  int _pageViews = 148;
  int _voucherUsages = 6;

  static const List<VoucherModel> availableVouchers = [
    VoucherModel(
      code: 'IGLOOP10',
      title: 'Promo Instagram Rp 10.000',
      description: 'Potongan langsung Rp 10.000 dari kampanye @loopkos.id',
      flatDiscount: 10000,
      minPurchase: 50000,
    ),
    VoucherModel(
      code: 'MABA2026',
      title: 'Diskon Maba 10%',
      description: 'Diskon 10% (maks. Rp 25.000) untuk mahasiswa baru',
      percentDiscount: 0.10,
      maxDiscount: 25000,
      minPurchase: 75000,
    ),
    VoucherModel(
      code: 'HEMATKOS',
      title: 'Hemat Pindahan Rp 20.000',
      description: 'Potongan Rp 20.000 minimal belanja Rp 150.000',
      flatDiscount: 20000,
      minPurchase: 150000,
    ),
  ];

  EcommerceStoreProvider() {
    _seedInitialData();
  }

  void _seedInitialData() {
    for (final p in MockData.products) {
      final id = p['id'].toString();
      _stockOverrides[id] = (p['stock'] as num?)?.toInt() ?? 1;
    }

    // Seed realistic demo transactions so Admin Panel & Analytics look rich immediately
    _localTransactions.addAll([
      {
        'id': 'LPK-2026-001',
        'buyerName': 'Dina Maharani',
        'sellerId': '1',
        'sellerName': 'Ahmad Rizki',
        'sellerPhone': '0812-3456-7890',
        'status': 'completed',
        'totalPrice': 240000,
        'deliveryMethod': 'courier',
        'deliveryAddress': 'Kost Putri Keputih Permai No. 8, Surabaya',
        'deliveryFee': 15000,
        'paymentMethod': 'ewallet_qris',
        'paymentGatewayRef': 'MID-SBX-884120',
        'courierName': 'LoopKos Express',
        'trackingNumber': 'LPK-EXP-26012401',
        'voucherCode': 'IGLOOP10',
        'voucherDiscount': 10000,
        'items': [
          {'id': '1', 'name': 'Kursi Belajar Ergonomis', 'price': 250000, 'qty': 1},
        ],
        'createdAt': '2026-12-05T10:15:00Z',
      },
      {
        'id': 'LPK-2026-002',
        'buyerName': 'Reza Pratama',
        'sellerId': '2',
        'sellerName': 'Siti Nurhaliza',
        'sellerPhone': '0812-3456-7890',
        'status': 'shipped',
        'totalPrice': 250000,
        'deliveryMethod': 'courier',
        'deliveryAddress': 'Asrama Mahasiswa ITS Blok C-12',
        'deliveryFee': 15000,
        'paymentMethod': 'gateway_va',
        'paymentGatewayRef': 'MID-SBX-884209',
        'courierName': 'J&T Express',
        'trackingNumber': 'JNT-8820194421',
        'voucherCode': 'HEMATKOS',
        'voucherDiscount': 20000,
        'items': [
          {'id': 'b2', 'name': 'Paket Dapur & Elektronik Kos', 'price': 250000, 'qty': 1},
        ],
        'createdAt': '2026-12-06T14:30:00Z',
      },
      {
        'id': 'LPK-2026-003',
        'buyerName': 'Fajar Nugroho',
        'sellerId': '3',
        'sellerName': 'Budi Santoso',
        'sellerPhone': '0812-3456-7890',
        'status': 'payment_verified',
        'totalPrice': 145000,
        'deliveryMethod': 'pickup',
        'deliveryAddress': 'Pickup di Kost Mulyorejo Indah',
        'deliveryFee': 0,
        'paymentMethod': 'cod',
        'paymentGatewayRef': 'COD-CAMPUS-309',
        'courierName': 'Ambil Sendiri (Pickup)',
        'trackingNumber': 'PICKUP-ITS-309',
        'items': [
          {'id': '12', 'name': 'Kompor Listrik Induksi Mini 500W', 'price': 145000, 'qty': 1},
        ],
        'createdAt': '2026-12-07T09:20:00Z',
      },
    ]);

    _returnRequests.add(
      const ReturnRequestModel(
        id: 'RET-001',
        transactionId: 'LPK-2026-001',
        buyerName: 'Dina Maharani',
        itemSummary: 'Kursi Belajar Ergonomis',
        reason: 'Bagian roda sedikit longgar saat diterima',
        notes: 'Mohon bantu tukar baut atau potongan sebagian.',
        status: 'pending',
        createdAt: '2026-12-07',
      ),
    );
  }

  // --- Wishlist ---
  Set<String> get wishlistIds => Set.unmodifiable(_wishlistIds);
  int get wishlistCount => _wishlistIds.length;
  bool isWishlisted(String productId) => _wishlistIds.contains(productId);

  void toggleWishlist(String productId) {
    if (_wishlistIds.contains(productId)) {
      _wishlistIds.remove(productId);
    } else {
      _wishlistIds.add(productId);
    }
    notifyListeners();
  }

  // --- Reviews ---
  List<ReviewModel> reviewsForProduct(String productId) {
    final custom = _reviewsByProduct[productId] ?? const <ReviewModel>[];
    return [...custom, ...MockData.reviews];
  }

  void addReview(String productId, ReviewModel review) {
    final list = _reviewsByProduct.putIfAbsent(productId, () => []);
    list.insert(0, review);
    notifyListeners();
  }

  // --- Stock Management (Admin) ---
  int stockForProduct(String productId, {int fallback = 1}) {
    return _stockOverrides[productId] ?? fallback;
  }

  void adjustStock(String productId, int delta, {int fallback = 1}) {
    final current = _stockOverrides[productId] ?? fallback;
    final next = current + delta;
    _stockOverrides[productId] = next < 0 ? 0 : next;
    notifyListeners();
  }

  void decrementStockForItems(List<CartItem> items) {
    for (final item in items) {
      if (item.isBundle) continue;
      final current = _stockOverrides[item.id] ?? item.maxStock;
      final next = current - item.quantity;
      _stockOverrides[item.id] = next < 0 ? 0 : next;
    }
    notifyListeners();
  }

  // --- Voucher Engine ---
  VoucherModel? findVoucher(String code) {
    final normalized = code.trim().toUpperCase();
    for (final v in availableVouchers) {
      if (v.code == normalized) return v;
    }
    return null;
  }

  // --- Transactions Overlay & Local Persistence ---
  List<Map<String, dynamic>> get allLocalTransactions =>
      List.unmodifiable(_localTransactions);

  Map<String, dynamic> enrichTransaction(Map<String, dynamic> tx) {
    final id = tx['id']?.toString() ?? '';
    final meta = _txMetaById[id];
    if (meta == null) return tx;
    return {...tx, ...meta};
  }

  Map<String, dynamic>? findLocalTransaction(String txId) {
    for (final tx in _localTransactions) {
      if (tx['id'].toString() == txId) {
        return enrichTransaction(tx);
      }
    }
    return null;
  }

  void recordTransaction(Map<String, dynamic> tx) {
    final id = tx['id'].toString();
    _txMetaById[id] = {
      ...(_txMetaById[id] ?? {}),
      ...tx,
    };
    final idx = _localTransactions.indexWhere((t) => t['id'].toString() == id);
    if (idx >= 0) {
      _localTransactions[idx] = {..._localTransactions[idx], ...tx};
    } else {
      _localTransactions.insert(0, Map<String, dynamic>.from(tx));
    }
    if ((tx['voucherCode']?.toString().isNotEmpty ?? false)) {
      _voucherUsages += 1;
    }
    notifyListeners();
  }

  void updateTransactionMeta(String txId, Map<String, dynamic> patch) {
    _txMetaById[txId] = {
      ...(_txMetaById[txId] ?? {}),
      ...patch,
    };
    final idx = _localTransactions.indexWhere((t) => t['id'].toString() == txId);
    if (idx >= 0) {
      _localTransactions[idx] = {..._localTransactions[idx], ...patch};
    }
    notifyListeners();
  }

  // --- Return Requests ---
  List<ReturnRequestModel> get returnRequests => List.unmodifiable(_returnRequests);

  ReturnRequestModel? returnForTransaction(String txId) {
    for (final r in _returnRequests) {
      if (r.transactionId == txId) return r;
    }
    return null;
  }

  void submitReturnRequest({
    required String transactionId,
    required String buyerName,
    required String itemSummary,
    required String reason,
    required String notes,
  }) {
    final id = 'RET-${(_returnRequests.length + 1).toString().padLeft(3, '0')}';
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _returnRequests.insert(
      0,
      ReturnRequestModel(
        id: id,
        transactionId: transactionId,
        buyerName: buyerName,
        itemSummary: itemSummary,
        reason: reason,
        notes: notes,
        status: 'pending',
        createdAt: dateStr,
      ),
    );
    updateTransactionMeta(transactionId, {'returnStatus': 'pending'});
  }

  void updateReturnStatus(String returnId, String newStatus) {
    final idx = _returnRequests.indexWhere((r) => r.id == returnId);
    if (idx < 0) return;
    final updated = _returnRequests[idx].copyWith(status: newStatus);
    _returnRequests[idx] = updated;
    updateTransactionMeta(updated.transactionId, {'returnStatus': newStatus});
  }

  // --- Analytics (Traffic, Conversion Rate, AOV, Impact) ---
  int get pageViews => _pageViews;
  int get voucherUsages => _voucherUsages;

  void trackPageView() {
    _pageViews += 1;
  }

  int get totalOrders => _localTransactions.length;

  int get totalGmv => _localTransactions.fold<int>(
        0,
        (sum, tx) => sum + ((tx['totalPrice'] as num?)?.toInt() ?? 0),
      );

  double get averageOrderValue =>
      totalOrders == 0 ? 0 : totalGmv / totalOrders;

  double get conversionRate =>
      _pageViews == 0 ? 0 : (totalOrders / _pageViews) * 100.0;

  int get totalItemsSold => _localTransactions.fold<int>(0, (sum, tx) {
        final items = tx['items'] as List? ?? const [];
        return sum + (items.isEmpty ? 1 : items.length);
      });

  double get totalWasteSavedKg => totalItemsSold * 3.2;
  double get totalCo2SavedKg => totalItemsSold * 1.8;

  String exportSalesCsv() {
    final buffer = StringBuffer();
    buffer.writeln(
      'OrderID,Buyer,Seller,Status,PaymentMethod,Courier,Resi,Voucher,TotalRp',
    );
    for (final tx in _localTransactions) {
      final row = [
        tx['id'] ?? '',
        tx['buyerName'] ?? 'Pembeli',
        tx['sellerName'] ?? 'Penjual',
        tx['status'] ?? '',
        tx['paymentMethod'] ?? 'manual_transfer',
        tx['courierName'] ?? tx['deliveryMethod'] ?? '',
        tx['trackingNumber'] ?? '-',
        tx['voucherCode'] ?? '-',
        tx['totalPrice'] ?? 0,
      ].map((v) => '"${v.toString().replaceAll('"', '""')}"').join(',');
      buffer.writeln(row);
    }
    return buffer.toString();
  }
}
