import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/database_helper.dart';
import 'product_form_screen.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  List<Product> _products = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final products = await DatabaseHelper.instance.getAllProducts(query: _query);
    setState(() {
      _products = products;
      _loading = false;
    });
  }

  Future<void> _delete(Product p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف "${p.name}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance.deleteProduct(p.barcode);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('قائمة المنتجات'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'ابحث بالاسم أو الكود بار...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (v) {
                _query = v;
                _load();
              },
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProductFormScreen()),
          );
          _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('منتج جديد'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? const Center(child: Text('لا توجد منتجات. أضف منتجًا أو استورد ملف CSV.'))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final p = _products[index];
                    return Dismissible(
                      key: ValueKey(p.barcode),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: (_) async {
                        await _delete(p);
                        return false; // نحن نتحكم بالتحديث يدويًا
                      },
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: p.quantity == 0
                              ? Colors.red.shade100
                              : Colors.green.shade100,
                          child: Text(
                            '${p.quantity}',
                            style: TextStyle(
                              fontSize: 12,
                              color: p.quantity == 0 ? Colors.red : Colors.green.shade800,
                            ),
                          ),
                        ),
                        title: Text(p.name),
                        subtitle: Text('كود: ${p.barcode}${p.category.isNotEmpty ? " • ${p.category}" : ""}'),
                        trailing: Text(
                          '${p.price.toStringAsFixed(2)} د.ج',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ProductFormScreen(product: p)),
                          );
                          _load();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
