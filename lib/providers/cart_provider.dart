import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../models/models.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get count => _items.length;

  bool get isEmpty => _items.isEmpty;

  bool containsItem(String id) => _items.any((i) => i.id == id);

  /// Resolves a non-empty seller identifier so missing backend `sellerId` values
  /// cannot bypass single-seller cart and checkout guards.
  static String resolveSellerId({
    Object? sellerId,
    Object? sellerName,
    Object? itemId,
  }) {
    final id = (sellerId ?? '').toString().trim();
    if (id.isNotEmpty) return id;
    final name = (sellerName ?? '').toString().trim().toLowerCase();
    if (name.isNotEmpty && name != 'penjual') {
      return 'name:$name';
    }
    final fallbackId = (itemId ?? '').toString().trim();
    return fallbackId.isNotEmpty ? 'unknown:$fallbackId' : 'unknown';
  }

  int get totalPrice {
    return _items.fold(0, (sum, item) {
      final safePrice = math.max(0, item.price);
      final safeDiscount = math.max(0, item.discount);
      final qty = math.max(1, item.quantity);
      return sum + (math.max(0, safePrice - safeDiscount) * qty);
    });
  }

  int get totalQuantity {
    return _items.fold(0, (sum, item) => sum + math.max(1, item.quantity));
  }

  bool hasDifferentSeller(String sellerId) {
    if (_items.isEmpty) return false;
    final incoming = sellerId.trim();
    if (incoming.isEmpty) return true;
    return _items.any((item) {
      final existing = item.sellerId.trim();
      return existing.isEmpty || existing != incoming;
    });
  }

  void addItem(CartItem item) {
    final idx = _items.indexWhere((i) => i.id == item.id);
    if (idx >= 0) {
      final existing = _items[idx];
      if (existing.quantity < existing.maxStock) {
        _items[idx] = existing.copyWith(quantity: existing.quantity + 1);
        notifyListeners();
      }
      return;
    }
    _items.add(item);
    notifyListeners();
  }

  void incrementQty(String id) {
    final idx = _items.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final existing = _items[idx];
    if (existing.quantity >= existing.maxStock) return;
    _items[idx] = existing.copyWith(quantity: existing.quantity + 1);
    notifyListeners();
  }

  void decrementQty(String id) {
    final idx = _items.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final existing = _items[idx];
    if (existing.quantity <= 1) {
      _items.removeAt(idx);
    } else {
      _items[idx] = existing.copyWith(quantity: existing.quantity - 1);
    }
    notifyListeners();
  }

  void replaceWithItem(CartItem item) {
    _items.clear();
    _items.add(item);
    notifyListeners();
  }

  void removeItem(String id) {
    _items.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
