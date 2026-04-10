import 'package:uuid/uuid.dart';

const _uuid = Uuid();

// ── PRODUCT ──────────────────────────────────────────────
class Product {
  final String id;
  String name;
  String? barcode;
  double price;
  int stock;
  String? category;
  final DateTime createdAt;

  Product({
    String? id,
    required this.name,
    this.barcode,
    required this.price,
    this.stock = 0,
    this.category,
    DateTime? createdAt,
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now();

  factory Product.fromMap(Map<String, dynamic> map) => Product(
        id: map['id'],
        name: map['name'],
        barcode: map['barcode'],
        price: (map['price'] as num).toDouble(),
        stock: map['stock'] as int,
        category: map['category'],
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'barcode': barcode,
        'price': price,
        'stock': stock,
        'category': category,
        'created_at': createdAt.toIso8601String(),
      };

  Product copyWith({String? name, String? barcode, double? price, int? stock, String? category}) =>
      Product(
        id: id,
        name: name ?? this.name,
        barcode: barcode ?? this.barcode,
        price: price ?? this.price,
        stock: stock ?? this.stock,
        category: category ?? this.category,
        createdAt: createdAt,
      );
}

// ── CART ITEM ──────────────────────────────────────────────
class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  double get subtotal => product.price * quantity;
}

// ── CUSTOMER ──────────────────────────────────────────────
class Customer {
  final String id;
  String name;
  String? phone;
  final DateTime createdAt;

  Customer({
    String? id,
    required this.name,
    this.phone,
    DateTime? createdAt,
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now();

  factory Customer.fromMap(Map<String, dynamic> map) => Customer(
        id: map['id'],
        name: map['name'],
        phone: map['phone'],
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'created_at': createdAt.toIso8601String(),
      };
}

// ── CREDIT ──────────────────────────────────────────────
class Credit {
  final String id;
  final String customerId;
  double amount;
  String? description;
  bool isPaid;
  final DateTime createdAt;
  DateTime? paidAt;

  Credit({
    String? id,
    required this.customerId,
    required this.amount,
    this.description,
    this.isPaid = false,
    DateTime? createdAt,
    this.paidAt,
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now();

  factory Credit.fromMap(Map<String, dynamic> map) => Credit(
        id: map['id'],
        customerId: map['customer_id'],
        amount: (map['amount'] as num).toDouble(),
        description: map['description'],
        isPaid: map['is_paid'] == 1,
        createdAt: DateTime.parse(map['created_at']),
        paidAt: map['paid_at'] != null ? DateTime.parse(map['paid_at']) : null,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'customer_id': customerId,
        'amount': amount,
        'description': description,
        'is_paid': isPaid ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'paid_at': paidAt?.toIso8601String(),
      };
}

// ── SALE ──────────────────────────────────────────────
class Sale {
  final String id;
  double total;
  String paymentType; // 'cash' | 'credit'
  String? customerId;
  final DateTime createdAt;

  Sale({
    String? id,
    required this.total,
    required this.paymentType,
    this.customerId,
    DateTime? createdAt,
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now();

  factory Sale.fromMap(Map<String, dynamic> map) => Sale(
        id: map['id'],
        total: (map['total'] as num).toDouble(),
        paymentType: map['payment_type'],
        customerId: map['customer_id'],
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'total': total,
        'payment_type': paymentType,
        'customer_id': customerId,
        'created_at': createdAt.toIso8601String(),
      };
}

// ── SALE ITEM ──────────────────────────────────────────────
class SaleItem {
  final String id;
  final String saleId;
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  SaleItem({
    String? id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  }) : id = id ?? _uuid.v4();

  factory SaleItem.fromMap(Map<String, dynamic> map) => SaleItem(
        id: map['id'],
        saleId: map['sale_id'],
        productId: map['product_id'],
        productName: map['product_name'],
        quantity: map['quantity'] as int,
        unitPrice: (map['unit_price'] as num).toDouble(),
        subtotal: (map['subtotal'] as num).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'sale_id': saleId,
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'unit_price': unitPrice,
        'subtotal': subtotal,
      };
}

// ── DAILY SUMMARY ──────────────────────────────────────────────
class DailySummary {
  final DateTime date;
  final int transactionCount;
  final double totalRevenue;
  final double cashTotal;
  final double creditTotal;
  final List<TopItem> topItems;

  DailySummary({
    required this.date,
    required this.transactionCount,
    required this.totalRevenue,
    required this.cashTotal,
    required this.creditTotal,
    required this.topItems,
  });
}

class TopItem {
  final String name;
  final int qty;
  final double revenue;
  TopItem({required this.name, required this.qty, required this.revenue});
}
