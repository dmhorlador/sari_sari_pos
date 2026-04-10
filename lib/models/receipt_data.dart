import '../models/models.dart';

class ReceiptData {
  final Sale sale;
  final List<SaleItem> items;
  final Customer? customer;
  final double cashReceived;
  final double change;
  final String storeName;
  final String storeAddress;
  final String storePhone;

  ReceiptData({
    required this.sale,
    required this.items,
    this.customer,
    required this.cashReceived,
    required this.change,
    required this.storeName,
    required this.storeAddress,
    required this.storePhone,
  });
}
