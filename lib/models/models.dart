class AuthUser {
  final String id;
  final String name;
  final String email;
  final String campus;
  final String? phone;
  final String? bankAccount;
  final String? bankName;
  final String role;
  final bool verified;
  final double rating;
  final int totalSales;
  final int totalPurchases;
  final String joinedAt;

  bool get isAdmin =>
      role.toLowerCase() == 'admin' ||
      email.toLowerCase() == 'admin@loopkos.id' ||
      email.toLowerCase() == 'azharaziziwork@gmail.com';

  AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.campus,
    this.phone,
    this.bankAccount,
    this.bankName,
    this.role = 'buyer',
    this.verified = false,
    this.rating = 5.0,
    this.totalSales = 0,
    this.totalPurchases = 0,
    required this.joinedAt,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      campus: (json['campus'] ?? '').toString(),
      phone: json['phone']?.toString(),
      bankAccount: json['bank_account']?.toString(),
      bankName: json['bank_name']?.toString(),
      role: (json['role'] ?? 'buyer').toString(),
      verified: json['verified'] == true,
      rating: (json['rating'] is num) ? (json['rating'] as num).toDouble() : 5.0,
      totalSales: (json['total_sales'] is num) ? (json['total_sales'] as num).toInt() : 0,
      totalPurchases: (json['total_purchases'] is num) ? (json['total_purchases'] as num).toInt() : 0,
      joinedAt: (json['joinedAt'] ?? json['created_at'] ?? DateTime.now().toIso8601String()).toString(),
    );
  }

  AuthUser copyWith({
    String? name,
    String? campus,
    String? phone,
    String? bankAccount,
    String? bankName,
  }) {
    return AuthUser(
      id: id,
      name: name ?? this.name,
      email: email,
      campus: campus ?? this.campus,
      phone: phone ?? this.phone,
      bankAccount: bankAccount ?? this.bankAccount,
      bankName: bankName ?? this.bankName,
      role: role,
      verified: verified,
      rating: rating,
      totalSales: totalSales,
      totalPurchases: totalPurchases,
      joinedAt: joinedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'campus': campus,
      'phone': phone,
      'bank_account': bankAccount,
      'bank_name': bankName,
      'verified': verified,
      'rating': rating,
      'total_sales': totalSales,
      'total_purchases': totalPurchases,
      'joinedAt': joinedAt,
    };
  }
}

class CartItem {
  final String id;
  final String name;
  final int price;
  final String category;
  final List<String> imageUrls;
  final String sellerId;
  final String sellerName;
  final String? sellerPhone;
  final String condition;
  final String location;
  final bool isBundle;
  final List<Map<String, dynamic>>? bundleItems;
  final int discount;
  final int quantity;
  final int maxStock;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.imageUrls,
    required this.sellerId,
    required this.sellerName,
    this.sellerPhone,
    required this.condition,
    required this.location,
    this.isBundle = false,
    this.bundleItems,
    this.discount = 0,
    this.quantity = 1,
    this.maxStock = 10,
  });

  /// Effective unit price after applying a clamped non-negative discount.
  int get effectivePrice {
    final safePrice = price < 0 ? 0 : price;
    final safeDiscount = discount < 0 ? 0 : discount;
    final net = safePrice - safeDiscount;
    return net < 0 ? 0 : net;
  }

  /// Effective line total accounting for item quantity.
  int get lineTotal => effectivePrice * (quantity < 1 ? 1 : quantity);

  CartItem copyWith({
    int? quantity,
    int? maxStock,
  }) {
    return CartItem(
      id: id,
      name: name,
      price: price,
      category: category,
      imageUrls: imageUrls,
      sellerId: sellerId,
      sellerName: sellerName,
      sellerPhone: sellerPhone,
      condition: condition,
      location: location,
      isBundle: isBundle,
      bundleItems: bundleItems,
      discount: discount,
      quantity: quantity ?? this.quantity,
      maxStock: maxStock ?? this.maxStock,
    );
  }
}

class ReviewModel {
  final String id;
  final String userName;
  final double rating;
  final String comment;
  final String date;

  const ReviewModel({
    required this.id,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.date,
  });
}

class VoucherModel {
  final String code;
  final String title;
  final String description;
  final int flatDiscount;
  final double percentDiscount;
  final int maxDiscount;
  final int minPurchase;

  const VoucherModel({
    required this.code,
    required this.title,
    required this.description,
    this.flatDiscount = 0,
    this.percentDiscount = 0,
    this.maxDiscount = 0,
    this.minPurchase = 0,
  });

  int calculateDiscount(int subtotal) {
    if (subtotal < minPurchase || subtotal <= 0) return 0;
    if (flatDiscount > 0) {
      return flatDiscount > subtotal ? subtotal : flatDiscount;
    }
    if (percentDiscount > 0) {
      final raw = (subtotal * percentDiscount).round();
      final capped = (maxDiscount > 0 && raw > maxDiscount) ? maxDiscount : raw;
      return capped > subtotal ? subtotal : capped;
    }
    return 0;
  }
}

class ReturnRequestModel {
  final String id;
  final String transactionId;
  final String buyerName;
  final String itemSummary;
  final String reason;
  final String notes;
  final String status; // pending, approved, rejected
  final String createdAt;

  const ReturnRequestModel({
    required this.id,
    required this.transactionId,
    required this.buyerName,
    required this.itemSummary,
    required this.reason,
    required this.notes,
    required this.status,
    required this.createdAt,
  });

  ReturnRequestModel copyWith({String? status}) {
    return ReturnRequestModel(
      id: id,
      transactionId: transactionId,
      buyerName: buyerName,
      itemSummary: itemSummary,
      reason: reason,
      notes: notes,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
