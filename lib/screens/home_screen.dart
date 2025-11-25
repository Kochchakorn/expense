import 'dart:core';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;
  List<TransactionModel> _recentTransactions = [];
  List<TransactionModel> _allTransactions = [];
  List<Wallet> _wallets = [];
  List<dynamic> _categories = [];
  double _totalIncome = 0.0;
  double _totalExpense = 0.0;
  double _totalBalance = 0.0;
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Load data in parallel
      final results = await Future.wait([
        FirestoreService.getTransactions(),
        FirestoreService.getWallets(),
        FirestoreService.getCategories(),
      ]);

      final transactions = results[0] as List<TransactionModel>;
      final wallets = results[1] as List<Wallet>;
      final categories = results[2] as List;

      // Calculate totals for current month
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0);

      final monthlyTransactions = transactions
          .where(
            (t) =>
                t.createdAt.isAfter(startOfMonth) &&
                t.createdAt.isBefore(endOfMonth.add(const Duration(days: 1))),
          )
          .toList();

      double totalIncome = 0.0;
      double totalExpense = 0.0;

      for (final transaction in monthlyTransactions) {
        if (transaction.type == TransactionType.income) {
          totalIncome += transaction.amount;
        } else if (transaction.type == TransactionType.expense) {
          totalExpense += transaction.amount;
        }
      }

      final totalBalance = wallets.fold(
        0.0,
        (sum, wallet) => sum + wallet.balance,
      );

      // Sort transactions by date (newest first) and take last 10
      transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final recentTransactions = transactions.take(10).toList();

      setState(() {
        _recentTransactions = recentTransactions;
        _allTransactions = transactions; // เก็บข้อมูลทั้งหมดไว้สำหรับปฏิทิน
        _wallets = wallets;
        _categories = categories;
        _totalIncome = totalIncome;
        _totalExpense = totalExpense;
        _totalBalance = totalBalance;
      });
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

  @override
Widget build(BuildContext context) {
  return Stack(
    children: [
      // เลเยอร์ล่าง = เนื้อหาจริงทั้งหมด
      RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBalanceSummary(),
                const SizedBox(height: 20),
                _buildMonthlySummary(),
                const SizedBox(height: 20),
                _buildCalendar(),
                const SizedBox(height: 20),
                _buildRecentTransactions(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),

      // เลเยอร์บน = ปุ่มเพิ่มบิล
      Positioned(
        bottom: 20,
        left: 0,
        right: 0,
        child: Center(
          child: Bill(context, _wallets, _loadData),
        ),
      ),

      // เลเยอร์บนสุด = isLoading overlay
      if (_isLoading)
        Container(
          color: Colors.black.withOpacity(0.3),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
    ],
  );
}

  void _showTransactionDetail(TransactionModel transaction) {
    showDialog(
      context: context,
      builder: (context) => _TransactionDetailDialog(
        transaction: transaction,
        onUpdate: () {
          _loadData(); // Reload data after update
        },
      ),
    );
  }

  Future<Map<String, String>> _getTransactionNames(
    TransactionModel transaction,
  ) async {
    try {
      // ใช้ข้อมูลที่โหลดไว้แล้วแทนการโหลดใหม่
      final categoryIndex = _categories.indexWhere(
        (cat) => cat.id == transaction.categoryId,
      );
      final walletIndex = _wallets.indexWhere(
        (w) => w.id == transaction.walletId,
      );

      return {
        'category': categoryIndex >= 0
            ? _categories[categoryIndex].name
            : transaction.categoryId,
        'wallet': walletIndex >= 0
            ? _wallets[walletIndex].name
            : transaction.walletId,
      };
    } catch (e) {
      return {
        'category': transaction.categoryId,
        'wallet': transaction.walletId,
      };
    }
  }

  Widget _buildBalanceSummary() {
    return Card(
      elevation: 4,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [Colors.teal.shade400, Colors.teal.shade600],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ยอดเงินรวม',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '฿${NumberFormat('#,##0.00').format(_totalBalance)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'จากกระเป๋าเงิน ${_wallets.length} ใบ',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ปฏิทินรายรับ-รายจ่าย',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _focusedDate = DateTime(
                            _focusedDate.year,
                            _focusedDate.month - 1,
                          );
                        });
                      },
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      DateFormat('MMMM yyyy').format(_focusedDate),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _focusedDate = DateTime(
                            _focusedDate.year,
                            _focusedDate.month + 1,
                          );
                        });
                      },
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildCalendarGrid(),
            const SizedBox(height: 16),
            _buildSelectedDateSummary(),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth = DateTime(_focusedDate.year, _focusedDate.month, 1);
    final lastDayOfMonth = DateTime(
      _focusedDate.year,
      _focusedDate.month + 1,
      0,
    );
    final startingWeekday =
        firstDayOfMonth.weekday % 7; // 0=Sunday, 1=Monday, etc.
    final daysInMonth = lastDayOfMonth.day;

    return Column(
      children: [
        // Header ชื่อวัน
        Row(
          children: ['อา', 'จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส']
              .map(
                (day) => Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        // ปฏิทิน
        ...List.generate((daysInMonth + startingWeekday + 6) ~/ 7, (weekIndex) {
          return Row(
            children: List.generate(7, (dayIndex) {
              final dayNumber = weekIndex * 7 + dayIndex - startingWeekday + 1;

              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const Expanded(child: SizedBox(height: 50));
              }

              final currentDate = DateTime(
                _focusedDate.year,
                _focusedDate.month,
                dayNumber,
              );
              final isSelected =
                  _selectedDate.year == currentDate.year &&
                  _selectedDate.month == currentDate.month &&
                  _selectedDate.day == currentDate.day;
              final isToday =
                  DateTime.now().year == currentDate.year &&
                  DateTime.now().month == currentDate.month &&
                  DateTime.now().day == currentDate.day;

              // หาข้อมูลรายรับ-รายจ่ายของวันนั้น
              final dayTransactions = _allTransactions
                  .where(
                    (t) =>
                        t.createdAt.year == currentDate.year &&
                        t.createdAt.month == currentDate.month &&
                        t.createdAt.day == currentDate.day,
                  )
                  .toList();

              final dayIncome = dayTransactions
                  .where((t) => t.type == TransactionType.income)
                  .fold(0.0, (sum, t) => sum + t.amount);
              final dayExpense = dayTransactions
                  .where((t) => t.type == TransactionType.expense)
                  .fold(0.0, (sum, t) => sum + t.amount);

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedDate = currentDate;
                    });
                  },
                  child: Container(
                    height: 50,
                    margin: const EdgeInsets.all(1),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.teal
                          : isToday
                          ? Colors.teal.shade100
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isToday ? Colors.teal : Colors.grey.shade300,
                        width: isToday ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dayNumber.toString(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected ? Colors.white : Colors.black,
                          ),
                        ),
                        if (dayIncome > 0 || dayExpense > 0) ...[
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (dayIncome > 0)
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.green,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              if (dayIncome > 0 && dayExpense > 0)
                                const SizedBox(width: 2),
                              if (dayExpense > 0)
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ],
    );
  }

  Widget _buildSelectedDateSummary() {
    final selectedTransactions = _allTransactions
        .where(
          (t) =>
              t.createdAt.year == _selectedDate.year &&
              t.createdAt.month == _selectedDate.month &&
              t.createdAt.day == _selectedDate.day,
        )
        .toList();

    final dayIncome = selectedTransactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final dayExpense = selectedTransactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Text(
            'วันที่ ${DateFormat('dd MMMM yyyy').format(_selectedDate)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_circle, color: Colors.green, size: 16),
                        const SizedBox(width: 4),
                        const Text(
                          'รายรับ',
                          style: TextStyle(fontSize: 12, color: Colors.green),
                        ),
                      ],
                    ),
                    Text(
                      '฿${NumberFormat('#,##0.00').format(dayIncome)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 30, width: 1, color: Colors.grey.shade300),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.remove_circle, color: Colors.red, size: 16),
                        const SizedBox(width: 4),
                        const Text(
                          'รายจ่าย',
                          style: TextStyle(fontSize: 12, color: Colors.red),
                        ),
                      ],
                    ),
                    Text(
                      '฿${NumberFormat('#,##0.00').format(dayExpense)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 30, width: 1, color: Colors.grey.shade300),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.account_balance,
                          color: Colors.blue,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'คงเหลือ',
                          style: TextStyle(fontSize: 12, color: Colors.blue),
                        ),
                      ],
                    ),
                    Text(
                      '฿${NumberFormat('#,##0.00').format(dayIncome - dayExpense)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: dayIncome - dayExpense >= 0
                            ? Colors.blue
                            : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (selectedTransactions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'รายการ ${selectedTransactions.length} รายการ',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMonthlySummary() {
    final savings = _totalIncome - _totalExpense;
    final savingsColor = savings >= 0 ? Colors.blue : Colors.red;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'สรุปเดือนนี้',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            // ใช้ Wrap แทน Row เพื่อป้องกัน overflow
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                SizedBox(
                  width:
                      (MediaQuery.of(context).size.width - 80) /
                      2, // คำนวณขนาดให้พอดี + เผื่อพื้นที่
                  child: _SummaryItem(
                    title: 'รายรับ',
                    amount: _totalIncome,
                    color: Colors.green,
                    icon: Icons.trending_up,
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 80) / 2,
                  child: _SummaryItem(
                    title: 'รายจ่าย',
                    amount: _totalExpense,
                    color: Colors.red,
                    icon: Icons.trending_down,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _SummaryItem(
              title: 'คงเหลือ',
              amount: savings,
              color: savingsColor,
              icon: savings >= 0 ? Icons.savings : Icons.warning,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'รายการล่าสุด',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
                    // Navigate to transactions screen
                  },
                  child: const Text('ดูทั้งหมด'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_recentTransactions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text(
                        'ยังไม่มีรายการ',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _recentTransactions.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final transaction = _recentTransactions[index];
                  final isIncome = transaction.type == TransactionType.income;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: InkWell(
                      onTap: () => _showTransactionDetail(transaction),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isIncome
                                  ? Colors.green.shade100
                                  : Colors.red.shade100,
                              radius: 22,
                              child: Icon(
                                isIncome ? Icons.add : Icons.remove,
                                color: isIncome ? Colors.green : Colors.red,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    transaction.title.isNotEmpty
                                        ? transaction.title
                                        : transaction.categoryId,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  FutureBuilder<Map<String, String>>(
                                    future: _getTransactionNames(transaction),
                                    builder: (context, snapshot) {
                                      final categoryName =
                                          snapshot.data?['category'] ??
                                          transaction.categoryId;
                                      final walletName =
                                          snapshot.data?['wallet'] ??
                                          transaction.walletId;

                                      return Row(
                                        children: [
                                          Icon(
                                            Icons.category,
                                            size: 14,
                                            color: Colors.grey[600],
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            categoryName,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Icon(
                                            Icons.account_balance_wallet,
                                            size: 14,
                                            color: Colors.grey[600],
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              walletName,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.access_time,
                                        size: 14,
                                        color: Colors.grey[600],
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        DateFormat(
                                          'dd/MM/yyyy HH:mm',
                                        ).format(transaction.createdAt),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (transaction.note != null &&
                                      transaction.note!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.note,
                                          size: 14,
                                          color: Colors.grey[600],
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            transaction.note!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                              fontStyle: FontStyle.italic,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 1,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${isIncome ? '+' : '-'}฿${NumberFormat('#,##0.00').format(transaction.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isIncome ? Colors.green : Colors.red,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Icon(
                                  Icons.edit,
                                  size: 16,
                                  color: Colors.grey[400],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// ส่วนที่ 1: แทนที่ฟังก์ชัน scanBill เดิมในเวอร์ชัน 2
// ==========================================

Future<void> scanBill(
  BuildContext context,
  List<Wallet> wallets,
  VoidCallback? onSaved,
) async {
  try {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
    );

    if (pickedFile == null) {
      print("ยกเลิกการเลือกรูป");
      return;
    }

    // แสดงรูปเพื่อยืนยัน
    bool? confirm = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("ยืนยันบิลนี้หรือไม่?"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                constraints: const BoxConstraints(maxHeight: 300),
                child: Image.file(File(pickedFile.path)),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("ยกเลิก"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("ยืนยัน"),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    // แสดง loading
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Text('กำลังสแกนบิล...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }

    // เริ่มสแกนบิล - ใช้แบบ default ที่รองรับหลายภาษา
    final inputImage = InputImage.fromFilePath(pickedFile.path);
    final textRecognizer = TextRecognizer(); // ใช้แบบ default
    final RecognizedText recognizedText = await textRecognizer.processImage(
      inputImage,
    );

    // Pattern หลักสำหรับหายอดเงิน:
    // 1. จำนวนเต็ม + ทศนิยม 2 ตำแหน่ง เช่น 185.50, 1,234.50
    // 2. รองรับมี/ไม่มีคอมม่า
    // 3. รองรับรูปแบบ 185.50/5 (เก็บแค่ส่วนหน้า)

    RegExp primaryPattern = RegExp(
      r'(\d{1,}(?:,\d{3})*\.?\d{0,2})(?:/\d+)?',
      multiLine: true,
    );

    List<double> allAmounts = [];
    Map<double, int> amountFrequency = {}; // นับความถี่ของแต่ละยอด

    print("🔍 === เริ่มสแกนบิล ===");

    // รวบรวมข้อความและหาตัวเลขทั้งหมด
    for (var block in recognizedText.blocks) {
      String blockText = block.text.trim();
      if (blockText.isEmpty) continue;

      print("📄 บรรทัด: $blockText");

      // หาตัวเลขที่ตรงกับ pattern
      for (final match in primaryPattern.allMatches(blockText)) {
        final amountStr = match.group(1);
        if (amountStr != null) {
          // ทำความสะอาด: ลบคอมม่า
          final cleanAmount = amountStr.replaceAll(',', '');
          final amount = double.tryParse(cleanAmount);

          // กรองตัวเลขที่สมเหตุสมผล (0.01 ถึง 1,000,000)
          if (amount != null && amount >= 0.01 && amount <= 1000000) {
            allAmounts.add(amount);
            amountFrequency[amount] = (amountFrequency[amount] ?? 0) + 1;
            print("  💰 พบยอดเงิน: ${amount.toStringAsFixed(2)} บาท");
          }
        }
      }
    }

    await textRecognizer.close();

    print("\n📊 === สรุปผลการสแกน ===");
    print("พบตัวเลขทั้งหมด: ${allAmounts.length} ตัว");

    if (allAmounts.isEmpty) {
      print("❌ ไม่พบยอดเงินในบิล");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ ไม่พบยอดเงินในบิล กรุณาลองอีกครั้ง'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    // ประมวลผลหายอดเงินที่เหมาะสม

    // 1. หายอดที่ปรากฏมากกว่า 1 ครั้ง (อาจเป็นยอดรวม)
    final repeatedAmounts = amountFrequency.entries
        .where((e) => e.value > 1)
        .map((e) => e.key)
        .toList();

    // 2. เรียงตัวเลขจากมากไปน้อย
    final sortedAmounts = allAmounts.toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    // 3. กรองตัวเลขที่มีทศนิยม 2 ตำแหน่ง (น่าจะเป็นเงินจริงๆ)
    final preciseAmounts = sortedAmounts.where((amount) {
      String amountStr = amount.toStringAsFixed(2);
      return amountStr.contains('.') && !amountStr.endsWith('.00');
    }).toList();

    // เลือกยอดเงินที่เหมาะสม
    double suggestedAmount;
    if (repeatedAmounts.isNotEmpty) {
      // มียอดที่ซ้ำ -> เอายอดที่ใหญ่สุดจากพวกนี้
      suggestedAmount = repeatedAmounts.reduce((a, b) => a > b ? a : b);
      print("✅ เลือกยอดที่ซ้ำและใหญ่ที่สุด: $suggestedAmount");
    } else if (preciseAmounts.isNotEmpty) {
      // มียอดที่มีทศนิยม -> เอายอดที่ใหญ่สุด
      suggestedAmount = preciseAmounts.first;
      print("✅ เลือกยอดที่มีทศนิยมและใหญ่ที่สุด: $suggestedAmount");
    } else {
      // ไม่มีทั้ง 2 แบบ -> เอายอดที่ใหญ่สุด
      suggestedAmount = sortedAmounts.first;
      print("✅ เลือกยอดที่ใหญ่สุด: $suggestedAmount");
    }

    print("พบยอดเงินทั้งหมด: $sortedAmounts");
    print("แนะนำยอด: $suggestedAmount บาท\n");

    // แสดง Dialog ให้เลือกยอดและประเภท
    if (context.mounted) {
      _showAmountConfirmDialog(
        context,
        suggestedAmount,
        sortedAmounts,
        wallets,
        onSaved,
      );
    }
  } catch (e) {
    print("❌ เกิดข้อผิดพลาด: $e");
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาด: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}

// ==========================================
// ส่วนที่ 2: ฟังก์ชันแสดง Dialog ยืนยันยอดเงิน
// ==========================================

void _showAmountConfirmDialog(
  BuildContext context,
  double suggestedAmount,
  List<double> allAmounts,
  List<Wallet> wallets,
  VoidCallback? onSaved,
) {
  double selectedAmount = suggestedAmount;

  showDialog(
    context: context,
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.receipt_long, color: Colors.teal.shade700),
                const SizedBox(width: 8),
                const Text("ยืนยันยอดเงินจากบิล"),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.teal.shade200),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          "ยอดเงินที่แนะนำ",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '฿${NumberFormat('#,##0.00').format(selectedAmount)}',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (allAmounts.length > 1) ...[
                    const SizedBox(height: 16),
                    const Text(
                      "หรือเลือกยอดเงินอื่น:",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // แสดงยอดเงินอื่นๆ ที่พบ (แสดงสูงสุด 5 ยอด)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: allAmounts.length,
                        itemBuilder: (context, index) {
                          final amount = allAmounts[index];
                          final isSelected = amount == selectedAmount;

                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  selectedAmount = amount;
                                });
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.teal.shade100
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.teal.shade400
                                        : Colors.grey.shade300,
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isSelected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_unchecked,
                                      color: isSelected
                                          ? Colors.teal.shade700
                                          : Colors.grey.shade600,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      '฿${NumberFormat('#,##0.00').format(amount)}',
                                      style: TextStyle(
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: isSelected ? 16 : 15,
                                        color: isSelected
                                            ? Colors.teal.shade900
                                            : Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    "เป็นรายการประเภทใด?",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "เลือกว่าต้องการบันทึกเป็นรายรับหรือรายจ่าย",
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text("ยกเลิก"),
              ),
              const SizedBox(width: 8),
              // ปุ่มบันทึกเป็นรายจ่าย
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  await _saveBillTransaction(
                    dialogContext,
                    wallets,
                    selectedAmount,
                    TransactionType.expense,
                    onSaved,
                  );
                },
                icon: const Icon(Icons.arrow_upward, size: 18),
                label: const Text("รายจ่าย"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade400,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // ปุ่มบันทึกเป็นรายรับ
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  await _saveBillTransaction(
                    dialogContext,
                    wallets,
                    selectedAmount,
                    TransactionType.income,
                    onSaved,
                  );
                },
                icon: const Icon(Icons.arrow_downward, size: 18),
                label: const Text("รายรับ"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade400,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

// ==========================================
// ส่วนที่ 3: ฟังก์ชันบันทึก Transaction (อัพเดทจากเวอร์ชัน 1)
// ==========================================

Future<void> _saveBillTransaction(
  BuildContext context,
  List<Wallet> wallets,
  double amount,
  TransactionType type,
  VoidCallback? onSaved,
) async {
  try {
    // ตรวจสอบว่ามี wallet หรือไม่
    if (wallets.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ ไม่พบกระเป๋าเงิน กรุณาสร้างกระเป๋าเงินก่อน'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final wallet = wallets.first;

    // ดึง userId จาก FirebaseAuth
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ ไม่พบข้อมูลผู้ใช้'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // สร้าง transaction โดยใช้ categoryId ที่ถูกต้อง
    final transaction = TransactionModel(
      id: '',
      title: 'บิลจากการสแกน',
      amount: amount,
      type: type,
      categoryId: type == TransactionType.expense
          ? '${userId}_food' // หมวดอาหาร
          : '${userId}_salary', // หมวดเงินเดือน
      walletId: wallet.id,
      createdAt: DateTime.now(),
      note: 'บันทึกอัตโนมัติจากการสแกนบิล',
    );

    // บันทึกลง Firebase
    await FirestoreService.addTransaction(transaction);

    // แจ้งเตือนสำเร็จ พร้อม emoji และ UI สวยงาม
    if (context.mounted) {
      final typeText = type == TransactionType.income ? "รายรับ" : "รายจ่าย";
      final icon = type == TransactionType.income ? "💰" : "💸";

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'บันทึก$typeText ${NumberFormat('#,##0.00').format(amount)} บาท สำเร็จ!',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: type == TransactionType.income
              ? Colors.green.shade600
              : Colors.red.shade600,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // โหลดข้อมูลใหม่เพื่ออัปเดต UI
      onSaved?.call();
    }
  } catch (e) {
    print("❌ เกิดข้อผิดพลาดในการบันทึก: $e");
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ เกิดข้อผิดพลาด: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// ==========================================
// ส่วนที่ 4: Widget ปุ่มเพิ่มบิล (ตามเวอร์ชัน 2)
// ==========================================

Widget Bill(BuildContext context, List<Wallet> wallets, VoidCallback? onSaved) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 20),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: Colors.white, width: 1.5),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 15,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 12),
          width: 50,
          height: 5,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        GestureDetector(
          onTap: () {
            scanBill(context, wallets, onSaved);
          },
          child: const Text(
            "เพิ่มบิล",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 0, 0, 0),
            ),
          ),
        ),
      ],
    ),
  );
}

class _SummaryItem extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;
  final IconData icon;

  const _SummaryItem({
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '฿${NumberFormat('#,##0.00').format(amount)}',
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionDetailDialog extends StatefulWidget {
  final TransactionModel transaction;
  final VoidCallback onUpdate;

  const _TransactionDetailDialog({
    required this.transaction,
    required this.onUpdate,
  });

  @override
  State<_TransactionDetailDialog> createState() =>
      _TransactionDetailDialogState();
}

class _TransactionDetailDialogState extends State<_TransactionDetailDialog> {
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  late TransactionType _selectedType;
  String _selectedCategoryId = '';
  String _selectedWalletId = '';
  String _categoryName = '';
  String _walletName = '';
  bool _isLoading = false;
  bool _isLoadingNames = true;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.transaction.title);
    _amountController = TextEditingController(
      text: widget.transaction.amount.toString(),
    );
    _noteController = TextEditingController(
      text: widget.transaction.note ?? '',
    );
    _selectedType = widget.transaction.type;
    _selectedCategoryId = widget.transaction.categoryId;
    _selectedWalletId = widget.transaction.walletId;
    _loadCategoryAndWalletNames();
  }

  Future<void> _loadCategoryAndWalletNames() async {
    try {
      // โหลดชื่อหมวดหมู่
      final categories = await FirestoreService.getCategories();
      final categoryIndex = categories.indexWhere(
        (cat) => cat.id == _selectedCategoryId,
      );
      final categoryName = categoryIndex >= 0
          ? categories[categoryIndex].name
          : _selectedCategoryId;

      // โหลดชื่อกระเป๋า
      final wallets = await FirestoreService.getWallets();
      final walletIndex = wallets.indexWhere((w) => w.id == _selectedWalletId);
      final walletName = walletIndex >= 0
          ? wallets[walletIndex].name
          : _selectedWalletId;

      setState(() {
        _categoryName = categoryName;
        _walletName = walletName;
        _isLoadingNames = false;
      });
    } catch (e) {
      setState(() {
        _categoryName = _selectedCategoryId;
        _walletName = _selectedWalletId;
        _isLoadingNames = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = _selectedType == TransactionType.income;

    return AlertDialog(
      title: Row(
        children: [
          CircleAvatar(
            backgroundColor: isIncome
                ? Colors.green.shade100
                : Colors.red.shade100,
            child: Icon(
              isIncome ? Icons.add : Icons.remove,
              color: isIncome ? Colors.green : Colors.red,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'รายละเอียดรายการ',
              style: const TextStyle(fontSize: 18),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _deleteTransaction,
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Transaction Type Toggle
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Text('รายรับ'),
                      selected: _selectedType == TransactionType.income,
                      onSelected: (selected) {
                        if (selected) {
                          setState(
                            () => _selectedType = TransactionType.income,
                          );
                        }
                      },
                      backgroundColor: Colors.green.shade50,
                      selectedColor: Colors.green.shade100,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: Text('รายจ่าย'),
                      selected: _selectedType == TransactionType.expense,
                      onSelected: (selected) {
                        if (selected) {
                          setState(
                            () => _selectedType = TransactionType.expense,
                          );
                        }
                      },
                      backgroundColor: Colors.red.shade50,
                      selectedColor: Colors.red.shade100,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Title Field
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'หัวข้อ',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 16),

              // Amount Field
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'จำนวนเงิน',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                  prefixText: '฿ ',
                ),
              ),
              const SizedBox(height: 16),

              // Category Field (read-only for now)
              TextField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'หมวดหมู่',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.category),
                  hintText: _isLoadingNames ? 'กำลังโหลด...' : _categoryName,
                ),
              ),
              const SizedBox(height: 16),

              // Wallet Field (read-only for now)
              TextField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'กระเป๋าเงิน',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.account_balance_wallet),
                  hintText: _isLoadingNames ? 'กำลังโหลด...' : _walletName,
                ),
              ),
              const SizedBox(height: 16),

              // Note Field
              TextField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'หมายเหตุ',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                ),
              ),
              const SizedBox(height: 16),

              // Date Info (read-only)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text(
                      'สร้างเมื่อ: ${DateFormat('dd/MM/yyyy HH:mm').format(widget.transaction.createdAt)}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _updateTransaction,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('บันทึก'),
        ),
      ],
    );
  }

  void _updateTransaction() async {
    if (_titleController.text.isEmpty || _amountController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('กรุณากรอกข้อมูลให้ครบ')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final amount = double.parse(_amountController.text);
      final updatedTransaction = widget.transaction.copyWith(
        title: _titleController.text,
        amount: amount,
        type: _selectedType,
        note: _noteController.text.isEmpty ? null : _noteController.text,
      );

      await FirestoreService.updateTransaction(updatedTransaction);

      if (mounted) {
        Navigator.pop(context);
        widget.onUpdate();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('อัปเดตรายการสำเร็จ!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _deleteTransaction() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบรายการ'),
        content: const Text('คุณต้องการลบรายการนี้หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ลบ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirestoreService.deleteTransaction(widget.transaction.id);
        if (mounted) {
          Navigator.pop(context);
          widget.onUpdate();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('ลบรายการสำเร็จ!')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
        }
      }
    }
  }
}
