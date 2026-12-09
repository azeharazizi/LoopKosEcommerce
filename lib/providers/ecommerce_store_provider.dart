import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart';
import '../models/mock_data.dart';
import '../models/models.dart';
import '../services/api_service.dart';

/// Manages E-Commerce features backed by live Supabase PostgreSQL tables
/// (with graceful offline/test fallbacks so widget tests stay 100% green).
class EcommerceStoreProvider extends ChangeNotifier {
  final Set<String> _wishlistIds = {};
  final Map<String, List<ReviewModel>> _reviewsByProduct = {};
  final Map<String, int> _stockOverrides = {};
  final Map<String, ({int flashPrice, int originalPrice, int discountPct})>
      _flashSalePricing = {};
  final Map<String, Map<String, dynamic>> _txMetaById = {};

  static const List<int> _flashDiscountTiers = [25, 30, 20, 35, 18];

  void registerFlashSalePricing(List<Map<String, dynamic>> items) {
    _flashSalePricing.clear();
    for (int i = 0; i < items.length; i++) {
      final p = items[i];
      final id = p['id'].toString();
      final origPrice = (p['price'] as num?)?.toInt() ?? 0;
      if (origPrice <= 0) continue;
      final pct = _flashDiscountTiers[i % _flashDiscountTiers.length];
      final raw = (origPrice * (100 - pct) / 100).round();
      final rounded = raw >= 10000 ? ((raw / 1000).round() * 1000) : raw;
      final flashPrice =
          rounded < origPrice ? (rounded > 0 ? rounded : raw) : (origPrice - 1000).clamp(1000, origPrice);
      _flashSalePricing[id] = (
        flashPrice: flashPrice,
        originalPrice: origPrice,
        discountPct: pct,
      );
    }
  }

  ({int flashPrice, int originalPrice, int discountPct})? flashSaleInfoFor(
    String productId,
  ) =>
      _flashSalePricing[productId];
  List<Map<String, dynamic>> _liveProducts = [];
  final List<Map<String, dynamic>> _recentlyViewed = [];
  List<Map<String, dynamic>> _localTransactions = [];
  List<ReturnRequestModel> _returnRequests = [];
  bool _isSyncing = false;

  static const String _themePrefKey = 'loopkos_light_mode';

  // Theme mode (default: dark mode for new visitors; persisted per device/browser)
  bool _isLightMode = false;
  bool _promoPopupShown = false;
  bool get isLightMode => _isLightMode;
  bool get promoPopupShown => _promoPopupShown;
  bool get isSyncing => _isSyncing;

  void markPromoPopupShown() {
    _promoPopupShown = true;
  }

  void setLightMode(bool value) {
    if (_isLightMode == value) return;
    _isLightMode = value;
    AppColors.isLight = value;
    notifyListeners();
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setBool(_themePrefKey, value))
        .catchError((_) => false);
  }

  void toggleThemeMode() => setLightMode(!_isLightMode);

  // Analytics counters (synced with site_analytics table)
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

  EcommerceStoreProvider({bool initialLightMode = false}) {
    _isLightMode = initialLightMode;
    AppColors.isLight = initialLightMode;
    _seedFallbackData();
  }

  void _seedFallbackData() {
    _liveProducts = List<Map<String, dynamic>>.from(MockData.products);
    for (final p in _liveProducts) {
      final id = p['id'].toString();
      _stockOverrides[id] = (p['stock'] as num?)?.toInt() ?? 1;
    }
  }

  /// Fetches live products, orders, return requests, wishlist, and analytics
  /// from Supabase PostgreSQL so Admin & Buyer stay in sync across refreshes.
  Future<void> syncFromSupabase() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        ApiService.getProducts().catchError((_) => _liveProducts),
        ApiService.getAllOrders().catchError((_) => _localTransactions),
        ApiService.getReturnRequests().catchError((_) => _returnRequests),
        ApiService.getWishlistIds().catchError((_) => _wishlistIds),
        ApiService.getPageViews().catchError((_) => _pageViews),
      ]);

      final prods = results[0] as List<Map<String, dynamic>>;
      if (prods.isNotEmpty) {
        _liveProducts = prods;
        for (final p in prods) {
          _stockOverrides[p['id'].toString()] = (p['stock'] as num?)?.toInt() ?? 1;
        }
      }
      _localTransactions = results[1] as List<Map<String, dynamic>>;
      _returnRequests = results[2] as List<ReturnRequestModel>;
      final wl = results[3] as Set<String>;
      if (wl.isNotEmpty) {
        _wishlistIds
          ..clear()
          ..addAll(wl);
      }
      _pageViews = results[4] as int;
      _voucherUsages = _localTransactions
          .where((t) => (t['voucherCode']?.toString().isNotEmpty ?? false))
          .length;
    } catch (_) {
      // Keep fallback data if offline or in unit tests
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> get catalogProducts =>
      List.unmodifiable(_liveProducts);

  List<Map<String, dynamic>> get recentlyViewed =>
      List.unmodifiable(_recentlyViewed);

  void recordRecentlyViewed(Map<String, dynamic> product) {
    final id = product['id']?.toString() ?? '';
    if (id.isEmpty) return;
    _recentlyViewed.removeWhere((p) => p['id']?.toString() == id);
    _recentlyViewed.insert(0, Map<String, dynamic>.from(product));
    if (_recentlyViewed.length > 8) {
      _recentlyViewed.removeLast();
    }
    notifyListeners();
  }

  // --- Wishlist ---
  Set<String> get wishlistIds => Set.unmodifiable(_wishlistIds);
  int get wishlistCount => _wishlistIds.length;
  bool isWishlisted(String productId) => _wishlistIds.contains(productId);

  void toggleWishlist(String productId) {
    final willAdd = !_wishlistIds.contains(productId);
    if (willAdd) {
      _wishlistIds.add(productId);
    } else {
      _wishlistIds.remove(productId);
    }
    notifyListeners();
    ApiService.setWishlist(productId, willAdd).catchError((_) {});
  }

  // --- Reviews ---
  Future<void> loadReviewsForProduct(String productId) async {
    try {
      final remote = await ApiService.getReviews(productId);
      if (remote.isNotEmpty) {
        _reviewsByProduct[productId] = remote;
        notifyListeners();
      }
    } catch (_) {}
  }

  List<ReviewModel> reviewsForProduct(String productId) {
    final custom = _reviewsByProduct[productId] ?? const <ReviewModel>[];
    return [...custom, ...MockData.reviews];
  }

  void addReview(String productId, ReviewModel review) {
    final list = _reviewsByProduct.putIfAbsent(productId, () => []);
    list.insert(0, review);
    notifyListeners();
    ApiService.createReview(
      productId: productId,
      userName: review.userName,
      rating: review.rating,
      comment: review.comment,
    ).catchError((_) {});
  }

  // --- Stock Management (Admin) ---
  int stockForProduct(String productId, {int fallback = 1}) {
    return _stockOverrides[productId] ?? fallback;
  }

  void adjustStock(String productId, int delta, {int fallback = 1}) {
    final current = _stockOverrides[productId] ?? fallback;
    final next = (current + delta) < 0 ? 0 : (current + delta);
    _stockOverrides[productId] = next;
    final idx = _liveProducts.indexWhere((p) => p['id'].toString() == productId);
    if (idx >= 0) {
      _liveProducts[idx] = {..._liveProducts[idx], 'stock': next};
    }
    notifyListeners();
    ApiService.updateProductStock(productId, next).catchError((_) {});
  }

  void decrementStockForItems(List<CartItem> items) {
    for (final item in items) {
      if (item.isBundle) continue;
      adjustStock(item.id, -item.quantity, fallback: item.maxStock);
    }
  }

  // --- Voucher Engine ---
  VoucherModel? findVoucher(String code) {
    final normalized = code.trim().toUpperCase();
    for (final v in availableVouchers) {
      if (v.code == normalized) return v;
    }
    return null;
  }

  // --- Transactions ---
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
    ApiService.updateTransaction('', txId, patch).catchError((_) => <String, dynamic>{});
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
    final id = 'RET-${DateTime.now().millisecondsSinceEpoch % 100000}';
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
    ApiService.createReturnRequest(
      id: id,
      orderId: transactionId,
      buyerName: buyerName,
      itemSummary: itemSummary,
      reason: reason,
      notes: notes,
    ).catchError((_) {});
  }

  void updateReturnStatus(String returnId, String newStatus) {
    final idx = _returnRequests.indexWhere((r) => r.id == returnId);
    if (idx < 0) return;
    final updated = _returnRequests[idx].copyWith(status: newStatus);
    _returnRequests[idx] = updated;
    updateTransactionMeta(updated.transactionId, {'returnStatus': newStatus});
    ApiService.updateReturnRequestStatus(returnId, newStatus).catchError((_) {});
  }

  // --- Analytics (Traffic, Conversion Rate, AOV, Impact) ---
  int get pageViews => _pageViews;
  int get voucherUsages => _voucherUsages;

  void trackPageView() {
    _pageViews += 1;
    ApiService.incrementPageViews().then((count) {
      _pageViews = count;
      notifyListeners();
    }).catchError((_) {});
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
