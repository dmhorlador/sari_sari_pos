import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../database/database_helper.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  Customer? _selectedCustomer;

  List<CartItem> get items => List.unmodifiable(_items);
  Customer? get selectedCustomer => _selectedCustomer;

  double get total => _items.fold(0, (sum, item) => sum + item.subtotal);
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  void setCustomer(Customer? customer) {
    _selectedCustomer = customer;
    notifyListeners();
  }

  void addProduct(Product product) {
    final idx = _items.indexWhere((i) => i.product.id == product.id);
    if (idx >= 0) {
      _items[idx].quantity++;
    } else {
      _items.add(CartItem(product: product));
    }
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.removeWhere((i) => i.product.id == productId);
    notifyListeners();
  }

  void updateQuantity(String productId, int qty) {
    final idx = _items.indexWhere((i) => i.product.id == productId);
    if (idx >= 0) {
      if (qty <= 0) {
        _items.removeAt(idx);
      } else {
        _items[idx].quantity = qty;
      }
      notifyListeners();
    }
  }

  void clear() {
    _items.clear();
    _selectedCustomer = null;
    notifyListeners();
  }

  Future<Sale?> checkout(String paymentType) async {
    if (_items.isEmpty) return null;

    final sale = Sale(
      total: total,
      paymentType: paymentType,
      customerId: paymentType == 'credit' ? _selectedCustomer?.id : null,
    );

    final saleItems = _items.map((cartItem) => SaleItem(
          saleId: sale.id,
          productId: cartItem.product.id,
          productName: cartItem.product.name,
          quantity: cartItem.quantity,
          unitPrice: cartItem.product.price,
          subtotal: cartItem.subtotal,
        )).toList();

    await DatabaseHelper.instance.insertSale(sale, saleItems);

    if (paymentType == 'credit' && _selectedCustomer != null) {
      final credit = Credit(
        customerId: _selectedCustomer!.id,
        amount: total,
        description: 'Utang - ${_items.map((i) => i.product.name).join(', ')}',
      );
      await DatabaseHelper.instance.insertCredit(credit);
    }

    clear();
    return sale;
  }
}
