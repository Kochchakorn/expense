import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/firestore_service.dart';
import '../models/wallet_model.dart';
import '../models/transaction_model.dart';

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});

  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  List<Wallet> wallets = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadWallets();
  }

  // ฟังก์ชันโง่ๆ โหลดกระเป๋า
  void loadWallets() async {
    setState(() {
      loading = true;
    });
    
    try {
      final result = await FirestoreService.getWallets();
      setState(() {
        wallets = result;
        loading = false;
      });
    } catch (e) {
      print('Error: $e');
      setState(() {
        loading = false;
      });
    }
  }

  // คำนวณยอดรวมแบบง่ายๆ
  double getTotalBalance() {
    double total = 0;
    for (var wallet in wallets) {
      total += wallet.balance;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // ปุ่มเพิ่มแบบย่อ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 48) / 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      loadWallets();
                    },
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('รีเฟรช'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 48) / 2,
                  child: ElevatedButton.icon(
                    onPressed: addNewWallet,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('เพิ่มกระเป๋า'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // แสดงยอดรวม (ลด padding)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.teal,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ยอดเงินรวม', style: TextStyle(color: Colors.white70)),
                    SizedBox(height: 5),
                  ],
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '฿${NumberFormat('#,##0.00').format(getTotalBalance())}',
                      style: const TextStyle(
                        color: Colors.white, 
                        fontSize: 24, 
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // แสดงรายการกระเป๋า
          Expanded(
            child: loading 
              ? const Center(child: CircularProgressIndicator())
              : wallets.isEmpty
                ? const Center(
                    child: Text('ยังไม่มีกระเป๋า\nกดปุ่มเพิ่มกระเป๋าด้านบน', 
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: wallets.length,
                    itemBuilder: (context, index) {
                      final wallet = wallets[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: getWalletColor(wallet.color),
                            child: Icon(
                              getWalletIcon(wallet.icon), 
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            wallet.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('${wallets.length} กระเป๋าทั้งหมด', overflow: TextOverflow.ellipsis),
                          trailing: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 140),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '฿${NumberFormat('#,##0.00').format(wallet.balance)}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: wallet.balance >= 0 ? Colors.green : Colors.red,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      editWallet(wallet);
                                    } else if (value == 'delete') {
                                      deleteWallet(wallet);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('แก้ไข'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('ลบ'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          onTap: () {
                            showWalletDetail(wallet);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // ฟังก์ชันโง่ๆ สำหรับสี
  Color getWalletColor(String colorStr) {
    try {
      return Color(int.parse(colorStr));
    } catch (e) {
      return Colors.teal;
    }
  }

  // ฟังก์ชันโง่ๆ สำหรับไอคอน
  IconData getWalletIcon(String iconStr) {
    try {
      return IconData(int.parse(iconStr), fontFamily: 'MaterialIcons');
    } catch (e) {
      return Icons.account_balance_wallet;
    }
  }

  // เพิ่มกระเป๋าใหม่แบบง่ายๆ
  void addNewWallet() {
    showDialog(
      context: context,
      builder: (context) => SimpleWalletDialog(
        onSave: (name, balance) {
          // สร้างกระเป๋าใหม่แบบง่ายๆ
          final wallet = Wallet(
            id: '',
            name: name,
            balance: balance,
            color: Colors.teal.value.toString(),
            icon: Icons.account_balance_wallet.codePoint.toString(),
            createdAt: DateTime.now(),
          );
          
          FirestoreService.addWallet(wallet).then((_) {
            loadWallets();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('เพิ่มกระเป๋าสำเร็จ!')),
            );
          });
        },
      ),
    );
  }

  // แก้ไขกระเป๋าแบบง่ายๆ
  void editWallet(Wallet wallet) {
    showDialog(
      context: context,
      builder: (context) => SimpleWalletDialog(
        initialName: wallet.name,
        initialBalance: wallet.balance,
        onSave: (name, balance) {
          final updatedWallet = wallet.copyWith(
            name: name,
            balance: balance,
          );
          
          FirestoreService.updateWallet(updatedWallet).then((_) {
            loadWallets();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('แก้ไขกระเป๋าสำเร็จ!')),
            );
          });
        },
      ),
    );
  }

  // ลบกระเป๋าแบบง่ายๆ
  void deleteWallet(Wallet wallet) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบกระเป๋า'),
        content: Text('คุณต้องการลบกระเป๋า "${wallet.name}" หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              FirestoreService.deleteWallet(wallet.id).then((_) {
                loadWallets();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ลบกระเป๋าสำเร็จ!')),
                );
              });
            },
            child: const Text('ลบ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // แสดงรายละเอียดและรายการของกระเป๋า
  void showWalletDetail(Wallet wallet) {
    showDialog(
      context: context,
      builder: (context) => _WalletDetailDialog(wallet: wallet),
    );
  }
}

// Dialog แบบง่ายๆ สำหรับเพิ่ม/แก้ไขกระเป๋า
class SimpleWalletDialog extends StatefulWidget {
  final String? initialName;
  final double? initialBalance;
  final Function(String name, double balance) onSave;

  const SimpleWalletDialog({
    super.key,
    this.initialName,
    this.initialBalance,
    required this.onSave,
  });

  @override
  State<SimpleWalletDialog> createState() => _SimpleWalletDialogState();
}

class _SimpleWalletDialogState extends State<SimpleWalletDialog> {
  final nameController = TextEditingController();
  final balanceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    nameController.text = widget.initialName ?? '';
    balanceController.text = widget.initialBalance?.toString() ?? '0';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initialName == null ? 'เพิ่มกระเป๋า' : 'แก้ไขกระเป๋า'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'ชื่อกระเป๋า',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: balanceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'ยอดเงินเริ่มต้น',
              border: OutlineInputBorder(),
              prefixText: '฿ ',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        ElevatedButton(
          onPressed: () {
            if (nameController.text.isNotEmpty) {
              final balance = double.tryParse(balanceController.text) ?? 0.0;
              widget.onSave(nameController.text, balance);
              Navigator.pop(context);
            }
          },
          child: const Text('บันทึก'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    balanceController.dispose();
    super.dispose();
  }
}

class _WalletDetailDialog extends StatefulWidget {
  final Wallet wallet;

  const _WalletDetailDialog({required this.wallet});

  @override
  State<_WalletDetailDialog> createState() => _WalletDetailDialogState();
}

class _WalletDetailDialogState extends State<_WalletDetailDialog> {
  List<TransactionModel> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWalletTransactions();
  }

  Future<void> _loadWalletTransactions() async {
    setState(() => _isLoading = true);
    try {
      final transactions = await FirestoreService.getWalletTransactions(widget.wallet.id, limit: 100);
      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
        );
      }
    }
  }

  Color getWalletColor(String colorStr) {
    try {
      return Color(int.parse(colorStr));
    } catch (e) {
      return Colors.teal;
    }
  }

  IconData getWalletIcon(String iconStr) {
    try {
      return IconData(int.parse(iconStr), fontFamily: 'MaterialIcons');
    } catch (e) {
      return Icons.account_balance_wallet;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: getWalletColor(widget.wallet.color),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Icon(
                          getWalletIcon(widget.wallet.icon),
                          color: getWalletColor(widget.wallet.color),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.wallet.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'สร้างเมื่อ: ${DateFormat('dd/MM/yyyy').format(widget.wallet.createdAt)}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'ยอดเงินคงเหลือ',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '฿${NumberFormat('#,##0.00').format(widget.wallet.balance)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Transaction List
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.history),
                        const SizedBox(width: 8),
                        Text(
                          'รายการทั้งหมด (${_transactions.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : _transactions.isEmpty
                              ? const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                                      SizedBox(height: 16),
                                      Text(
                                        'ยังไม่มีรายการ',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: _transactions.length,
                                  separatorBuilder: (context, index) => const Divider(),
                                  itemBuilder: (context, index) {
                                    final transaction = _transactions[index];
                                    final isIncome = transaction.type == TransactionType.income;
                                    
                                    return ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: isIncome 
                                            ? Colors.green.shade100 
                                            : Colors.red.shade100,
                                        child: Icon(
                                          isIncome ? Icons.add : Icons.remove,
                                          color: isIncome ? Colors.green : Colors.red,
                                        ),
                                      ),
                                      title: Text(
                                        transaction.title.isNotEmpty
                                            ? transaction.title
                                            : transaction.categoryId,
                                        style: const TextStyle(fontWeight: FontWeight.w500),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('หมวดหมู่: ${transaction.categoryId}'),
                                          Text(
                                            DateFormat('dd/MM/yyyy HH:mm').format(
                                              transaction.createdAt,
                                            ),
                                          ),
                                          if (transaction.note != null && transaction.note!.isNotEmpty)
                                            Text(
                                              'หมายเหตุ: ${transaction.note}',
                                              style: const TextStyle(fontStyle: FontStyle.italic),
                                            ),
                                        ],
                                      ),
                                      trailing: Text(
                                        '${isIncome ? '+' : '-'}฿${NumberFormat('#,##0.00').format(transaction.amount)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isIncome ? Colors.green : Colors.red,
                                          fontSize: 16,
                                        ),
                                      ),
                                      isThreeLine: transaction.note != null && transaction.note!.isNotEmpty,
                                    );
                                  },
                                ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}