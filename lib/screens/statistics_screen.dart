import 'package:flutter/material.dart';
import '../services/database_helper.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  bool _loading = true;

  double _todayTotal = 0;
  int _todayCount = 0;
  double _todayProfit = 0;
  double _weekTotal = 0;
  int _weekCount = 0;
  double _weekProfit = 0;
  double _monthTotal = 0;
  int _monthCount = 0;
  double _monthProfit = 0;

  List<Map<String, dynamic>> _topProducts = [];
  List<Map<String, dynamic>> _dailySales = [];
  List _lowStock = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final db = DatabaseHelper.instance;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    final results = await Future.wait([
      db.getSalesTotalSince(todayStart),
      db.getSalesCountSince(todayStart),
      db.getProfitSince(todayStart),
      db.getSalesTotalSince(weekStart),
      db.getSalesCountSince(weekStart),
      db.getProfitSince(weekStart),
      db.getSalesTotalSince(monthStart),
      db.getSalesCountSince(monthStart),
      db.getProfitSince(monthStart),
      db.getTopProducts(limit: 5),
      db.getDailySalesLastNDays(7),
      db.getLowStockProducts(threshold: 5),
    ]);

    if (!mounted) return;
    setState(() {
      _todayTotal = results[0] as double;
      _todayCount = results[1] as int;
      _todayProfit = results[2] as double;
      _weekTotal = results[3] as double;
      _weekCount = results[4] as int;
      _weekProfit = results[5] as double;
      _monthTotal = results[6] as double;
      _monthCount = results[7] as int;
      _monthProfit = results[8] as double;
      _topProducts = results[9] as List<Map<String, dynamic>>;
      _dailySales = results[10] as List<Map<String, dynamic>>;
      _lowStock = results[11] as List;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإحصائيات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _PeriodCard(
                          title: 'اليوم',
                          total: _todayTotal,
                          count: _todayCount,
                          profit: _todayProfit,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PeriodCard(
                          title: 'هذا الأسبوع',
                          total: _weekTotal,
                          count: _weekCount,
                          profit: _weekProfit,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PeriodCard(
                          title: 'هذا الشهر',
                          total: _monthTotal,
                          count: _monthCount,
                          profit: _monthProfit,
                          color: Colors.deepOrange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('مبيعات آخر 7 أيام', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  _WeeklyChart(dailySales: _dailySales),
                  const SizedBox(height: 24),
                  Text('الأكثر مبيعًا', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (_topProducts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('لا توجد بيانات مبيعات بعد'),
                    )
                  else
                    Card(
                      child: Column(
                        children: _topProducts.map((p) {
                          final qty = (p['totalQty'] as num).toInt();
                          final revenue = (p['totalRevenue'] as num).toDouble();
                          return ListTile(
                            leading: const Icon(Icons.star, color: Colors.amber),
                            title: Text(p['name'] as String),
                            subtitle: Text('الكمية المباعة: $qty'),
                            trailing: Text(
                              '${revenue.toStringAsFixed(2)} د.ج',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.red),
                      const SizedBox(width: 8),
                      Text('تنبيه نفاد المخزون (5 أو أقل)',
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_lowStock.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('كل المنتجات متوفرة بكمية جيدة ✅'),
                    )
                  else
                    Card(
                      color: Colors.red.shade50,
                      child: Column(
                        children: _lowStock.map((p) {
                          return ListTile(
                            leading: const Icon(Icons.error_outline, color: Colors.red),
                            title: Text(p.name as String),
                            subtitle: Text('الكمية المتبقية: ${p.quantity}'),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  final String title;
  final double total;
  final int count;
  final double profit;
  final Color color;

  const _PeriodCard({
    required this.title,
    required this.total,
    required this.count,
    required this.profit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              '${total.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Text('د.ج', style: TextStyle(fontSize: 11)),
            const SizedBox(height: 4),
            Text('$count عملية', style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(
              'الربح: ${profit.toStringAsFixed(0)} د.ج',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: profit >= 0 ? Colors.green.shade700 : Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// رسم بياني بسيط بالأعمدة بدون الحاجة لمكتبة خارجية
class _WeeklyChart extends StatelessWidget {
  final List<Map<String, dynamic>> dailySales;

  const _WeeklyChart({required this.dailySales});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      return DateTime(d.year, d.month, d.day);
    });

    final totalsByDay = <String, double>{
      for (final d in days) _key(d): 0.0,
    };

    for (final row in dailySales) {
      final day = row['day'] as String; // yyyy-MM-dd
      final total = (row['total'] as num?)?.toDouble() ?? 0.0;
      if (totalsByDay.containsKey(day)) {
        totalsByDay[day] = total;
      }
    }

    final maxValue = totalsByDay.values.fold<double>(0, (m, v) => v > m ? v : m);
    const chartHeight = 120.0;
    const weekdayNames = ['اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: days.map((d) {
            final value = totalsByDay[_key(d)] ?? 0.0;
            final barHeight = maxValue == 0 ? 4.0 : (value / maxValue) * chartHeight;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value > 0 ? value.toStringAsFixed(0) : '',
                  style: const TextStyle(fontSize: 9, color: Colors.grey),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 22,
                  height: barHeight < 4 ? 4 : barHeight,
                  decoration: BoxDecoration(
                    color: value > 0 ? Colors.indigo : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  weekdayNames[d.weekday - 1],
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
