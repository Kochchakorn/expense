import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';
import '../models/transaction_model.dart';
import '../models/category_model.dart';
import '../models/wallet_model.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool loading = true;
  String selectedPeriod = 'thisMonth';
  String selectedWalletId = 'all'; // เพิ่มตัวเลือกกระเป๋า
  
  // ข้อมูลแบบง่ายๆ
  List<TransactionModel> allTransactions = [];
  List<Category> allCategories = [];
  List<Wallet> allWallets = []; // เพิ่มรายการกระเป๋า
  List<SimpleChartData> expenseChart = [];
  List<SimpleChartData> incomeChart = [];

  @override
  void initState() {
    super.initState();
    loadAllData();
  }

  // โหลดข้อมูลแบบง่ายๆ
  void loadAllData() async {
    setState(() {
      loading = true;
    });

    try {
      // โหลดทุกอย่างพร้อมกัน
      final transactions = await FirestoreService.getTransactions();
      final categories = await FirestoreService.getCategories();
      final wallets = await FirestoreService.getWallets();
      
      setState(() {
        allTransactions = transactions;
        allCategories = categories;
        allWallets = wallets;
        loading = false;
      });
      
      print('Loaded ${allWallets.length} wallets');
      
      // คำนวณกราฟ
      calculateCharts();
      
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        loading = false;
      });
    }
  }

  // คำนวณข้อมูลกราฟแบบง่ายๆ
  void calculateCharts() {
    final (startDate, endDate) = getDateRange();
    
    // กรองตามวันที่และกระเป๋า
    var filteredTransactions = allTransactions.where((t) =>
        t.createdAt.isAfter(startDate) && t.createdAt.isBefore(endDate)
    ).toList();
    
    // กรองตามกระเป๋าถ้าเลือกกระเป๋าเฉพาะ
    if (selectedWalletId != 'all') {
      filteredTransactions = filteredTransactions.where((t) =>
          t.walletId == selectedWalletId
      ).toList();
    }
    
    final walletName = getWalletName(selectedWalletId);
    print('Filtered ${filteredTransactions.length} transactions for $selectedPeriod, wallet: $walletName');

    // แยกรายจ่าย-รายรับตามหมวดหมู่
    Map<String, double> expenseByCategory = {};
    Map<String, double> incomeByCategory = {};
    
    for (var transaction in filteredTransactions) {
      final categoryName = getCategoryName(transaction.categoryId);
      
      if (transaction.type == TransactionType.expense) {
        expenseByCategory[categoryName] = 
            (expenseByCategory[categoryName] ?? 0) + transaction.amount;
      } else {
        incomeByCategory[categoryName] = 
            (incomeByCategory[categoryName] ?? 0) + transaction.amount;
      }
    }
    
    print('Expense categories: ${expenseByCategory.keys.toList()}');
    print('Income categories: ${incomeByCategory.keys.toList()}');

    setState(() {
      // สร้างข้อมูลกราหแบบง่ายๆ พร้อมสีที่แตกต่าง
      expenseChart = expenseByCategory.entries.map((entry) {
        final index = expenseByCategory.keys.toList().indexOf(entry.key);
        return SimpleChartData(
          name: entry.key,
          value: entry.value,
          color: getChartColors()[index % getChartColors().length],
        );
      }).toList();
      
      incomeChart = incomeByCategory.entries.map((entry) {
        final index = incomeByCategory.keys.toList().indexOf(entry.key);
        return SimpleChartData(
          name: entry.key,
          value: entry.value,
          color: getChartColors()[index % getChartColors().length],
        );
      }).toList();
    });
  }

  // หาชื่อหมวดหมู่จาก ID แบบง่ายๆ
  String getCategoryName(String categoryId) {
    try {
      final category = allCategories.firstWhere((c) => 
          c.id == categoryId || categoryId.endsWith('_${c.id}')
      );
      return category.name;
    } catch (e) {
      print('Category not found for ID: $categoryId');
      return 'อื่นๆ';
    }
  }

  // หาชื่อกระเป๋าจาก ID แบบง่ายๆ
  String getWalletName(String walletId) {
    if (walletId == 'all') {
      return 'ทุกกระเป๋า';
    }
    
    try {
      final wallet = allWallets.firstWhere((w) => w.id == walletId);
      return wallet.name;
    } catch (e) {
      print('Wallet not found for ID: $walletId');
      return 'ไม่ทราบ';
    }
  }

  // สีกราฟแบบง่ายๆ ที่แตกต่างกัน
  List<Color> getChartColors() {
    return [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.brown,
      Colors.indigo,
      Colors.amber,
      Colors.lime,
      Colors.cyan,
    ];
  }

  // ฟังก์ชันสำหรับสีกระเป๋าแบบง่ายๆ
  Color getWalletColor(String colorStr) {
    try {
      return Color(int.parse(colorStr));
    } catch (e) {
      return Colors.teal;
    }
  }

  // ฟังก์ชันสำหรับไอคอนกระเป๋าแบบง่ายๆ
  IconData getWalletIcon(String iconStr) {
    try {
      return IconData(int.parse(iconStr), fontFamily: 'MaterialIcons');
    } catch (e) {
      return Icons.account_balance_wallet;
    }
  }

  // ช่วงวันที่แบบง่ายๆ
  (DateTime, DateTime) getDateRange() {
    final now = DateTime.now();
    switch (selectedPeriod) {
      case 'thisWeek':
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        return (startOfWeek, now);
      case 'thisMonth':
        return (DateTime(now.year, now.month, 1), now);
      case 'last3Months':
        return (DateTime(now.year, now.month - 2, 1), now);
      case 'thisYear':
        return (DateTime(now.year, 1, 1), now);
      default:
        return (DateTime(now.year, now.month, 1), now);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ปุ่มเลือกช่วงเวลาและกระเป๋าแบบง่ายๆ
        Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // เลือกช่วงเวลา
              Row(
                children: [
                  const Text('ช่วงเวลา: '),
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedPeriod,
                      items: [
                        DropdownMenuItem(value: 'thisWeek', child: Text('สัปดาห์นี้')),
                        DropdownMenuItem(value: 'thisMonth', child: Text('เดือนนี้')),
                        DropdownMenuItem(value: 'last3Months', child: Text('3 เดือนล่าสุด')),
                        DropdownMenuItem(value: 'thisYear', child: Text('ปีนี้')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          selectedPeriod = value!;
                        });
                        calculateCharts();
                      },
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
              
              // เลือกกระเป๋า
              Row(
                children: [
                  const Text('กระเป๋า: '),
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedWalletId,
                      items: [
                        // ทุกกระเป๋า
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('💰 ทุกกระเป๋า (รวม)', 
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                        ),
                        const DropdownMenuItem(value: '', child: Divider()),
                        // รายการกระเป๋าแต่ละอัน
                        ...allWallets.map((wallet) => DropdownMenuItem(
                          value: wallet.id,
                          child: Row(
                            children: [
                              Icon(getWalletIcon(wallet.icon), 
                                size: 16, color: getWalletColor(wallet.color)),
                              const SizedBox(width: 8),
                              Expanded(child: Text(wallet.name)),
                              Text(
                                '(฿${NumberFormat('#,##0').format(wallet.balance)})',
                                style: TextStyle(
                                  fontSize: 12, 
                                  color: wallet.balance >= 0 ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        )),
                      ].where((item) => item.value != '').toList(), // กรอง divider ออก
                      onChanged: (value) {
                        if (value != null && value.isNotEmpty) {
                          setState(() {
                            selectedWalletId = value;
                          });
                          calculateCharts();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        // เนื้อหา
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      const TabBar(
                        tabs: [
                          Tab(text: '💸 รายจ่าย'),
                          Tab(text: '💰 รายรับ'),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            buildExpenseTab(),
                            buildIncomeTab(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget buildExpenseTab() {
    if (expenseChart.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.money_off, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('ไม่มีข้อมูลรายจ่าย', style: TextStyle(fontSize: 18)),
            Text('ลองเปลี่ยนช่วงเวลาดู', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    final total = expenseChart.fold(0.0, (sum, item) => sum + item.value);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ยอดรวม
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('รายจ่ายรวม', style: TextStyle(fontSize: 18)),
                  Text(
                    '฿${NumberFormat('#,##0.00').format(total)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // กราฟวงกลมแบบง่ายๆ
          Container(
            height: 200,
            child: CustomPaint(
              size: Size.infinite,
              painter: SimplePieChartPainter(expenseChart),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // รายการแบบง่ายๆ
          Expanded(
            child: ListView.builder(
              itemCount: expenseChart.length,
              itemBuilder: (context, index) {
                final item = expenseChart[index];
                final percent = (item.value / total * 100).toStringAsFixed(1);
                
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: item.color,
                      radius: 12,
                    ),
                    title: Text(item.name),
                    subtitle: Text('$percent%'),
                    trailing: Text(
                      '฿${NumberFormat('#,##0').format(item.value)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildIncomeTab() {
    if (incomeChart.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.money, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('ไม่มีข้อมูลรายรับ', style: TextStyle(fontSize: 18)),
            Text('ลองเปลี่ยนช่วงเวลาดู', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    final total = incomeChart.fold(0.0, (sum, item) => sum + item.value);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ยอดรวม
          Card(
            color: Colors.green.shade50,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('รายรับรวม', style: TextStyle(fontSize: 18)),
                  Text(
                    '฿${NumberFormat('#,##0.00').format(total)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // กราฟวงกลมแบบง่ายๆ
          Container(
            height: 200,
            child: CustomPaint(
              size: Size.infinite,
              painter: SimplePieChartPainter(incomeChart),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // รายการแบบง่ายๆ
          Expanded(
            child: ListView.builder(
              itemCount: incomeChart.length,
              itemBuilder: (context, index) {
                final item = incomeChart[index];
                final percent = (item.value / total * 100).toStringAsFixed(1);
                
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: item.color,
                      radius: 12,
                    ),
                    title: Text(item.name),
                    subtitle: Text('$percent%'),
                    trailing: Text(
                      '฿${NumberFormat('#,##0').format(item.value)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// คลาสข้อมูลกราฟแบบง่ายๆ
class SimpleChartData {
  final String name;
  final double value;
  final Color color;
  
  SimpleChartData({
    required this.name,
    required this.value,
    required this.color,
  });
}

// Painter วาดกราฟวงกลมแบบง่ายๆ
class SimplePieChartPainter extends CustomPainter {
  final List<SimpleChartData> data;
  
  SimplePieChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width < size.height ? size.width / 3 : size.height / 3;
    
    final total = data.fold(0.0, (sum, item) => sum + item.value);
    
    double startAngle = -90 * (3.14159 / 180); // เริ่มจากด้านบน
    
    for (var item in data) {
      final sweepAngle = (item.value / total) * 2 * 3.14159;
      
      final paint = Paint()
        ..color = item.color
        ..style = PaintingStyle.fill;
      
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );
      
      startAngle += sweepAngle;
    }
    
    // วงกลมตรงกลางแบบง่ายๆ
    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(center, radius * 0.6, innerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}