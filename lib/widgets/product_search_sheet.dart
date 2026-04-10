import 'package:flutter/material.dart';
import '../models/models.dart';
import '../database/database_helper.dart';
import '../theme.dart';

class ProductSearchSheet extends StatefulWidget {
  final void Function(Product) onSelected;
  const ProductSearchSheet({super.key, required this.onSelected});

  @override
  State<ProductSearchSheet> createState() => _ProductSearchSheetState();
}

class _ProductSearchSheetState extends State<ProductSearchSheet> {
  List<Product> _products = [];
  List<Product> _filtered = [];
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(() {
      final q = _searchCtrl.text.toLowerCase();
      setState(() {
        _filtered = q.isEmpty
            ? _products
            : _products.where((p) =>
                p.name.toLowerCase().contains(q) ||
                (p.barcode?.contains(q) ?? false)).toList();
      });
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _products = await DatabaseHelper.instance.getAllProducts();
    setState(() => _filtered = _products);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scrollCtrl) => Column(children: [
        // Handle
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          width: 40, height: 4,
          decoration: BoxDecoration(
            color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Text('Add Product', style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded),
              color: AppTheme.textSecondary,
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: TextField(
            controller: _searchCtrl,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Search products...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: _filtered.length,
            itemBuilder: (ctx, i) {
              final p = _filtered[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: ListTile(
                  onTap: () {
                    Navigator.pop(context);
                    widget.onSelected(p);
                  },
                  leading: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(child: Text('🏷️',
                        style: TextStyle(fontSize: 20))),
                  ),
                  title: Text(p.name,
                      style: Theme.of(context).textTheme.titleMedium),
                  subtitle: Text('Stock: ${p.stock}',
                      style: TextStyle(
                        color: p.stock < 5 ? AppTheme.warning : AppTheme.textSecondary,
                        fontSize: 12,
                      )),
                  trailing: Text(formatPeso(p.price),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppTheme.accent, fontWeight: FontWeight.w700)),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
