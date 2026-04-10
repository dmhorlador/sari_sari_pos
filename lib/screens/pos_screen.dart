import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../models/models.dart';
import '../models/receipt_data.dart';
import '../models/store_settings.dart';
import '../database/database_helper.dart';
import '../services/receipt_service.dart';
import '../services/printer_manager.dart';
import '../theme.dart';
import '../widgets/product_search_sheet.dart';
import '../widgets/checkout_dialog.dart';
import '../widgets/barcode_scanner_sheet.dart';
import 'receipt_preview_screen.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  void _showScanner() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => BarcodeScannerSheet(
        onScanned: (barcode) async {
          final product = await DatabaseHelper.instance.getProductByBarcode(barcode);
          if (!mounted) return;
          if (product != null) {
            context.read<CartProvider>().addProduct(product);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Added: ${product.name}'),
              backgroundColor: AppTheme.success,
              duration: const Duration(seconds: 1),
            ));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Product not found: $barcode'),
              backgroundColor: AppTheme.warning,
            ));
          }
        },
      ),
    );
  }

  void _showProductSearch() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => ProductSearchSheet(
        onSelected: (product) {
          context.read<CartProvider>().addProduct(product);
        },
      ),
    );
  }

  void _showCheckout() {
    final cart = context.read<CartProvider>();
    if (cart.items.isEmpty) return;
    showDialog(
      context: context,
      builder: (_) => CheckoutDialog(
        total: cart.total,
        onCheckout: (paymentType, customer, cashReceived, change) async {
          if (paymentType == 'credit') cart.setCustomer(customer);
          final sale = await cart.checkout(paymentType);
          if (!mounted || sale == null) return;

          // Fetch items for receipt
          final items = await DatabaseHelper.instance.getSaleItems(sale.id);
          final settings = StoreSettings.instance;

          final receipt = ReceiptData(
            sale: sale,
            items: items,
            customer: customer,
            cashReceived: cashReceived,
            change: change,
            storeName: settings.storeName,
            storeAddress: settings.storeAddress,
            storePhone: settings.storePhone,
          );

          // Auto-print if enabled
          if (settings.autoPrintAfterSale) {
            final bytes = ReceiptService.instance.buildEscPosBytes(receipt);
            await PrinterManager.instance.printBytes(bytes);
          }

          if (!mounted) return;

          // Show receipt preview
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => ReceiptPreviewScreen(receipt: receipt),
          ));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<CartProvider>(
        builder: (context, cart, _) {
          return Column(
            children: [
              // Header
              Container(
                color: AppTheme.surface,
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 16, right: 16, bottom: 12,
                ),
                child: Row(
                  children: [
                    const Text('🛒', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 10),
                    Text('Sari-Sari POS',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppTheme.primary, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    IconButton(
                      onPressed: _showScanner,
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      color: AppTheme.accent,
                      tooltip: 'Scan Barcode',
                    ),
                    IconButton(
                      onPressed: _showProductSearch,
                      icon: const Icon(Icons.search_rounded),
                      color: AppTheme.textSecondary,
                      tooltip: 'Search Product',
                    ),
                  ],
                ),
              ),

              // Cart items
              Expanded(
                child: cart.items.isEmpty
                    ? _buildEmptyCart()
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: cart.items.length,
                        itemBuilder: (ctx, i) => _CartItemTile(item: cart.items[i]),
                      ),
              ),

              // Order summary & checkout
              if (cart.items.isNotEmpty) _buildOrderSummary(context, cart),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('🛍️', style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text('Cart is empty',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          Text('Scan a barcode or search for products',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _showScanner,
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                label: const Text('Scan'),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accent,
                    foregroundColor: Colors.black),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _showProductSearch,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text('Search'),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.surfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(BuildContext context, CartProvider cart) {
    return Container(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 16,
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Row(children: [
            Text('${cart.itemCount} items',
                style: Theme.of(context).textTheme.bodyMedium),
            const Spacer(),
            Text('Total:', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(width: 8),
            Text(formatPeso(cart.total),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppTheme.accent, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.read<CartProvider>().clear(),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Clear'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textSecondary,
                  side: const BorderSide(color: AppTheme.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _showCheckout,
                icon: const Icon(Icons.point_of_sale_rounded, size: 18),
                label: const Text('Checkout'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final CartItem item;
  const _CartItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(child: Text('🏪', style: TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.name,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(formatPeso(item.product.price),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.accent)),
              ],
            ),
          ),
          // Quantity controls
          Row(
            children: [
              _QtyBtn(
                icon: Icons.remove_rounded,
                onTap: () => cart.updateQuantity(item.product.id, item.quantity - 1),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text('${item.quantity}',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              _QtyBtn(
                icon: Icons.add_rounded,
                onTap: () => cart.updateQuantity(item.product.id, item.quantity + 1),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Text(formatPeso(item.subtotal),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30, height: 30,
        decoration: BoxDecoration(
          color: AppTheme.border,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: AppTheme.textPrimary),
      ),
    );
  }
}
