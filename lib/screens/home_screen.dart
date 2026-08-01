import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../services/database_helper.dart';
import 'scan_screen.dart';
import 'product_list_screen.dart';
import 'product_form_screen.dart';
import 'import_csv_screen.dart';
import 'cart_screen.dart';
import 'sales_history_screen.dart';
import 'statistics_screen.dart';
import 'settings_screen.dart';
import 'stock_update_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _productsCount = 0;
  double _todayTotal = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final count = await DatabaseHelper.instance.getProductsCount();
    final total = await DatabaseHelper.instance.getTodayTotal();
    if (mounted) {
      setState(() {
        _productsCount = count;
        _todayTotal = total;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('تسيير السوبرماركات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'إعدادات المتجر',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.inventory_2,
                    label: 'عدد المنتجات',
                    value: '$_productsCount',
                    color: Colors.indigo,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.payments,
                    label: 'مبيعات اليوم',
                    value: '${_todayTotal.toStringAsFixed(2)} د.ج',
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _MenuTile(
              icon: Icons.qr_code_scanner,
              title: 'مسح الباركود',
              subtitle: 'مسح المنتجات بالكاميرا وإضافتها للسلة',
              color: Colors.teal,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ScanScreen()),
                );
              },
            ),
            _MenuTile(
              icon: Icons.list_alt,
              title: 'قائمة المنتجات',
              subtitle: 'عرض، تعديل، وحذف المنتجات، والبحث',
              color: Colors.indigo,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProductListScreen()),
                );
                _loadStats();
              },
            ),
            _MenuTile(
              icon: Icons.add_box,
              title: 'إضافة منتج يدويًا',
              subtitle: 'إدخال منتج جديد بالاسم والسعر والكمية مباشرة',
              color: Colors.purple,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProductFormScreen()),
                );
                _loadStats();
              },
            ),
            _MenuTile(
              icon: Icons.inventory_2,
              title: 'تحديث المخزون',
              subtitle: 'إضافة كمية جديدة بمسح الباركود أو البحث عن السلعة',
              color: Colors.teal,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StockUpdateScreen()),
                );
                _loadStats();
              },
            ),
            _MenuTile(
              icon: Icons.bar_chart,
              title: 'الإحصائيات',
              subtitle: 'المبيعات اليومية والأسبوعية والشهرية، أفضل المنتجات',
              color: Colors.blueGrey,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StatisticsScreen()),
                );
              },
            ),
            _MenuTile(
              icon: Icons.upload_file,
              title: 'استيراد من CSV',
              subtitle: 'تحميل قائمة المنتجات من ملف CSV',
              color: Colors.orange,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ImportCsvScreen()),
                );
                _loadStats();
              },
            ),
            _MenuTile(
              icon: Icons.shopping_cart,
              title: 'السلة الحالية',
              subtitle: '${cart.itemCount} منتج - ${cart.total.toStringAsFixed(2)} د.ج',
              color: Colors.deepOrange,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                );
                _loadStats();
              },
            ),
            _MenuTile(
              icon: Icons.receipt_long,
              title: 'سجل المبيعات',
              subtitle: 'عرض جميع عمليات البيع وإعادة طباعة الفواتير',
              color: Colors.brown,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SalesHistoryScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_back_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
