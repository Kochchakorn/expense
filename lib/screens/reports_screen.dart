import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/pie_chart_widget.dart';
import '../services/firestore_service.dart';
import '../models/transaction_model.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  String _selectedPeriod = 'thisMonth';
  bool _isLoading = true;
  
  final List<Map<String, dynamic>> _periods = [
    {'id': 'thisWeek', 'name': 'สัปดาห์นี้'},
    {'id': 'thisMonth', 'name': 'เดือนนี้'},
    {'id': 'last3Months', 'name': '3 เดือนที่แล้ว'},
    {'id': 'thisYear', 'name': 'ปีนี้'},
  ];

  // Data from Firebase
  List<ChartData> _expenseData = [];
  List<ChartData> _incomeData = [];
  List<Map<String, dynamic>> _monthlyTrends = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      await Future.wait([
        _loadCategoryStats(),
        _loadMonthlyTrends(),
      ]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการโหลดข้อมูล: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadCategoryStats() async {
    final (startDate, endDate) = _getDateRange();
    final transactions = await FirestoreService.getTransactions();
    
    // Filter transactions by date range
    final filteredTransactions = transactions.where((t) => 
        t.createdAt.isAfter(startDate) && t.createdAt.isBefore(endDate.add(const Duration(days: 1)))
    ).toList();
    
    // Group by category and type
    final Map<String, double> expensesByCategory = {};
    final Map<String, double> incomeByCategory = {};
    
    for (final transaction in filteredTransactions) {
      if (transaction.type == TransactionType.expense) {
        expensesByCategory[transaction.categoryId] = 
            (expensesByCategory[transaction.categoryId] ?? 0) + transaction.amount;
      } else if (transaction.type == TransactionType.income) {
        incomeByCategory[transaction.categoryId] = 
            (incomeByCategory[transaction.categoryId] ?? 0) + transaction.amount;
      }
    }
    
    setState(() {
      _expenseData = expensesByCategory.entries.map((entry) => 
        ChartData(entry.key, entry.value, _getCategoryColor(entry.key))
      ).toList();
      
      _incomeData = incomeByCategory.entries.map((entry) => 
        ChartData(entry.key, entry.value, _getCategoryColor(entry.key))
      ).toList();
    });
  }

  Future<void> _loadMonthlyTrends() async {
    final transactions = await FirestoreService.getTransactions();
    final Map<String, Map<String, double>> monthlyData = {};
    
    // Get last 6 months
    final now = DateTime.now();
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final monthKey = DateFormat('MMM', 'th').format(month);
      monthlyData[monthKey] = {'income': 0.0, 'expense': 0.0};
    }
    
    for (final transaction in transactions) {
      final month = DateFormat('MMM', 'th').format(transaction.createdAt);
      if (monthlyData.containsKey(month)) {
        if (transaction.type == TransactionType.income) {
          monthlyData[month]!['income'] = monthlyData[month]!['income']! + transaction.amount;
        } else {
          monthlyData[month]!['expense'] = monthlyData[month]!['expense']! + transaction.amount;
        }
      }
    }
    
    setState(() {
      _monthlyTrends = monthlyData.entries.map((entry) => {
        'month': entry.key,
        'income': entry.value['income'],
        'expense': entry.value['expense'],
      }).toList();
    });
  }

  (DateTime, DateTime) _getDateRange() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 'thisWeek':
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        return (startOfWeek, now);
      case 'thisMonth':
        return (DateTime(now.year, now.month, 1), now);
      case 'last3Months':
        return (DateTime(now.year, now.month - 3, 1), now);
      case 'thisYear':
        return (DateTime(now.year, 1, 1), now);
      default:
        return (DateTime(now.year, now.month, 1), now);
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'อาหาร':
      case 'food':
        return Colors.red;
      case 'เดินทาง':
      case 'travel':
        return Colors.blue;
      case 'บันเทิง':
      case 'entertainment':
        return Colors.purple;
      case 'ของใช้':
      case 'shopping':
        return Colors.orange;
      case 'สุขภาพ':
      case 'health':
        return Colors.green;
      case 'เงินเดือน':
      case 'salary':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('รายงาน'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          PopupMenuButton<String>(
            initialValue: _selectedPeriod,
            onSelected: (value) {
              setState(() => _selectedPeriod = value);
              _loadData(); // Reload data with new period
            },
            itemBuilder: (context) => _periods.map<PopupMenuEntry<String>>((period) {
              return PopupMenuItem<String>(
                value: period['id'],
                child: Text(period['name']),
              );
            }).toList(),
          ),
        ],
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'รายจ่าย'),
                  Tab(text: 'รายรับ'),
                  Tab(text: 'แนวโน้ม'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildExpenseTab(),
                    _buildIncomeTab(),
                    _buildTrendTab(),
                  ],
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildExpenseTab() {
    final totalExpense = _expenseData.fold(0.0, (sum, data) => sum + data.value);
    
    if (_expenseData.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pie_chart, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('ไม่มีข้อมูลรายจ่าย', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'รายจ่ายรวม',
                        style: TextStyle(fontSize: 16),
                      ),
                      Text(
                        '฿${NumberFormat('#,##0.00').format(totalExpense)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Chart and Legend
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Pie Chart
                    SizedBox(
                      height: 200,
                      child: PieChartWidget(chartData: _expenseData),
                    ),
                    const SizedBox(height: 16),
                    
                    // Legend
                    Expanded(
                      child: ListView(
                        children: _expenseData.map((data) {
                          final percentage = ((data.value / totalExpense) * 100).toStringAsFixed(1);
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: data.color,
                              radius: 8,
                            ),
                            title: Text(data.name),
                            subtitle: Text('$percentage%'),
                            trailing: Text(
                              '฿${NumberFormat('#,##0.00').format(data.value)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeTab() {
    final totalIncome = _incomeData.fold(0.0, (sum, data) => sum + data.value);
    
    if (_incomeData.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pie_chart, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('ไม่มีข้อมูลรายรับ', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'รายรับรวม',
                        style: TextStyle(fontSize: 16),
                      ),
                      Text(
                        '฿${NumberFormat('#,##0.00').format(totalIncome)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Chart and Legend
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Pie Chart
                    SizedBox(
                      height: 200,
                      child: PieChartWidget(chartData: _incomeData),
                    ),
                    const SizedBox(height: 16),
                    
                    // Legend
                    Expanded(
                      child: ListView(
                        children: _incomeData.map((data) {
                          final percentage = ((data.value / totalIncome) * 100).toStringAsFixed(1);
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: data.color,
                              radius: 8,
                            ),
                            title: Text(data.name),
                            subtitle: Text('$percentage%'),
                            trailing: Text(
                              '฿${NumberFormat('#,##0.00').format(data.value)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendTab() {
    if (_monthlyTrends.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.trending_up, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('ไม่มีข้อมูลแนวโน้ม', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'แนวโน้มรายรับ-รายจ่าย',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: CustomPaint(
                      painter: _TrendChartPainter(_monthlyTrends),
                      child: Container(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Statistics
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'สถิติ',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _StatRow(
                      label: 'รายรับเฉลี่ยต่อเดือน',
                      value: _monthlyTrends.isNotEmpty
                          ? _monthlyTrends.fold(0.0, (sum, month) => sum + (month['income'] as double)) / _monthlyTrends.length
                          : 0.0,
                      color: Colors.green,
                    ),
                    _StatRow(
                      label: 'รายจ่ายเฉลี่ยต่อเดือน',
                      value: _monthlyTrends.isNotEmpty
                          ? _monthlyTrends.fold(0.0, (sum, month) => sum + (month['expense'] as double)) / _monthlyTrends.length
                          : 0.0,
                      color: Colors.red,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            '฿${NumberFormat('#,##0.00').format(value)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;

  _TrendChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final incomePoints = <Offset>[];
    final expensePoints = <Offset>[];

    final maxValue = data.fold(0.0, (max, month) {
      final income = month['income'] as double;
      final expense = month['expense'] as double;
      return [max, income, expense].reduce((a, b) => a > b ? a : b);
    });

    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final incomeY = size.height - ((data[i]['income'] as double) / maxValue) * size.height;
      final expenseY = size.height - ((data[i]['expense'] as double) / maxValue) * size.height;

      incomePoints.add(Offset(x, incomeY));
      expensePoints.add(Offset(x, expenseY));
    }

    // Draw income line
    paint.color = Colors.green;
    for (int i = 0; i < incomePoints.length - 1; i++) {
      canvas.drawLine(incomePoints[i], incomePoints[i + 1], paint);
    }

    // Draw expense line
    paint.color = Colors.red;
    for (int i = 0; i < expensePoints.length - 1; i++) {
      canvas.drawLine(expensePoints[i], expensePoints[i + 1], paint);
    }

    // Draw points
    paint.style = PaintingStyle.fill;
    for (final point in incomePoints) {
      paint.color = Colors.green;
      canvas.drawCircle(point, 4, paint);
    }
    for (final point in expensePoints) {
      paint.color = Colors.red;
      canvas.drawCircle(point, 4, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}