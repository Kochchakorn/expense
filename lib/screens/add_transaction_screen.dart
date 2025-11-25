import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/firestore_service.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../models/category_model.dart';
import '../utils/icon_helper.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  
  String _selectedType = 'expense';
  String _selectedCategory = '';
  String _selectedWallet = '';
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  List<Category> _categories = [];
  List<Wallet> _wallets = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      final results = await Future.wait([
        FirestoreService.getCategories(),
        FirestoreService.getWallets(),
      ]);
      
      _categories = results[0] as List<Category>;
      _wallets = results[1] as List<Wallet>;
      
      // Set default selections
      if (_categories.isNotEmpty) {
        _selectedCategory = _categories.first.id;
      }
      if (_wallets.isNotEmpty) {
        _selectedWallet = _wallets.first.id;
      }
      
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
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

  Color _getColorFromString(String colorValue) {
    try {
      // Try parsing as int first (color value)
      final intValue = int.tryParse(colorValue);
      if (intValue != null) {
        return Color(intValue);
      }
      
      // Fallback to name-based colors
      switch (colorValue.toLowerCase()) {
        case 'red': return Colors.red;
        case 'blue': return Colors.blue;
        case 'green': return Colors.green;
        case 'orange': return Colors.orange;
        case 'purple': return Colors.purple;
        case 'teal': return Colors.teal;
        default: return Colors.grey;
      }
    } catch (e) {
      return Colors.grey;
    }
  }
  IconData _getIconFromCode(String? code) {
  if (code == null) return Icons.help_outline;

  // ลองแปลงเป็นตัวเลขก่อน
  final numeric = int.tryParse(code);
  if (numeric != null) {
    // สร้าง Map ของ icon ที่ใช้บ่อยเพื่อให้เป็น const
    return _getIconFromCodePoint(numeric);
  }

  // ถ้าเป็นชื่อ icon
  return _getIconFromName(code);
}

// ฟังก์ชันช่วยสำหรับแปลง codePoint เป็น IconData
IconData _getIconFromCodePoint(int codePoint) {
  // Map ของ codePoint ที่ใช้บ่อยในแอป
  const Map<int, IconData> iconMap = {
    0xe57f: Icons.restaurant,          // restaurant
    0xe539: Icons.directions_car,      // directions_car
    0xe02c: Icons.movie,               // movie
    0xea26: Icons.shopping_bag,        // shopping_bag
    0xe548: Icons.local_hospital,      // local_hospital
    0xe227: Icons.attach_money,        // attach_money
    0xe8f9: Icons.work,                // work
    0xe8e5: Icons.trending_up,         // trending_up
    0xe84e: Icons.account_balance_wallet, // wallet
  };

  // ถ้าพบใน map ให้ใช้ icon จาก map (เป็น const)
  if (iconMap.containsKey(codePoint)) {
    return iconMap[codePoint]!;
  }

  // ถ้าไม่พบ ให้ fallback ไปใช้ icon default
  // แทนที่จะสร้าง IconData ใหม่ (non-const)
  return Icons.category;
}

// ฟังก์ชันช่วยสำหรับแปลงชื่อเป็น IconData
IconData _getIconFromName(String code) {
  switch (code.toLowerCase()) {
    case 'restaurant':
      return Icons.restaurant;
    case 'directions_car':
      return Icons.directions_car;
    case 'movie':
      return Icons.movie;
    case 'shopping_bag':
      return Icons.shopping_bag;
    case 'local_hospital':
      return Icons.local_hospital;
    case 'attach_money':
      return Icons.attach_money;
    case 'work':
      return Icons.work;
    case 'trending_up':
      return Icons.trending_up;
    case 'account_balance_wallet':
      return Icons.account_balance_wallet;
    case 'category':
      return Icons.category;
    case 'food_bank':
      return Icons.food_bank;
    case 'commute':
      return Icons.commute;
    case 'celebration':
      return Icons.celebration;
    case 'shopping_cart':
      return Icons.shopping_cart;
    case 'medical_services':
      return Icons.medical_services;
    case 'payments':
      return Icons.payments;
    case 'business_center':
      return Icons.business_center;
    case 'show_chart':
      return Icons.show_chart;
    default:
      return Icons.category;
  }
}

// IconData _getIconFromCode(String? code) {
//   if (code == null) return Icons.help_outline;

//   // 1) ถ้าเป็นตัวเลข → ใช้เป็น codePoint (IconData)
//   final numeric = int.tryParse(code);
//   if (numeric != null) {
//     return IconData(numeric, fontFamily: 'MaterialIcons');
//   }

//   // 2) ถ้าเป็นชื่อ icon → แปลงชื่อ
//   switch (code.toLowerCase()) {
//     case 'restaurant':
//       return Icons.restaurant;
//     case 'directions_car':
//       return Icons.directions_car;
//     case 'movie':
//       return Icons.movie;
//     case 'shopping_bag':
//       return Icons.shopping_bag;
//     case 'local_hospital':
//       return Icons.local_hospital;
//     case 'attach_money':
//       return Icons.attach_money;
//     case 'work':
//       return Icons.work;
//     case 'trending_up':
//       return Icons.trending_up;
//     default:
//       return Icons.category;
//   }
// }



  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Transaction Type Toggle
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ประเภท', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedType = 'expense'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: _selectedType == 'expense' ? Colors.red : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.trending_down,
                                      color: _selectedType == 'expense' ? Colors.white : Colors.grey,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'รายจ่าย',
                                      style: TextStyle(
                                        color: _selectedType == 'expense' ? Colors.white : Colors.grey,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedType = 'income'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: _selectedType == 'income' ? Colors.green : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.trending_up,
                                      color: _selectedType == 'income' ? Colors.white : Colors.grey,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'รายรับ',
                                      style: TextStyle(
                                        color: _selectedType == 'income' ? Colors.white : Colors.grey,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Amount Input
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('จำนวนเงิน', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          prefixText: '฿ ',
                          hintText: '0.00',
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'กรุณาใส่จำนวนเงิน';
                          }
                          if (double.tryParse(value) == null) {
                            return 'กรุณาใส่ตัวเลขที่ถูกต้อง';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Title Input
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('รายการ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'เช่น ค่าอาหารเที่ยง, ค่าน้ำมัน',
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'กรุณาใส่ชื่อรายการ';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Category Selection
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('หมวดหมู่', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _categories.length,
                          itemBuilder: (context, index) {
                            final category = _categories[index];
                            final isSelected = _selectedCategory == category.id;
                            final color = _getColorFromString(category.color);
                            final icon = _getIconFromCode(category.iconValue);
                            

                            
                            return Padding(
                              padding: const EdgeInsets.only(right: 12.0),
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedCategory = category.id),
                                child: Column(
                                  children: [
                                    CircleAvatar(
                                      radius: 30,
                                      backgroundColor: isSelected ? color : Colors.grey[200],
                                      child: Icon(
                                        icon,
                                        color: isSelected ? Colors.white : Colors.grey,
                                        size: 30,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      category.name,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        color: isSelected ? color : Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Wallet and Date
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('กระเป๋า', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedWallet.isEmpty ? null : _selectedWallet,
                              decoration: const InputDecoration(border: OutlineInputBorder()),
                              items: _wallets.map((wallet) {
                                return DropdownMenuItem(
                                  value: wallet.id,
                                  child: Text(wallet.name),
                                );
                              }).toList(),
                              onChanged: (value) => setState(() => _selectedWallet = value!),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('วันที่', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: _selectDate,
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_today),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Note Input
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('หมายเหตุ (ไม่บังคับ)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _noteController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'เพิ่มรายละเอียด...',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              
              // ปุ่มบันทึกแบบง่ายๆ
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveTransaction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(16),
                  ),
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('บันทึกรายการ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              
              const SizedBox(height: 32),
            ],
          ),
        ),
      );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveTransaction() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCategory.isEmpty || _selectedWallet.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('กรุณาเลือกหมวดหมู่และกระเป๋า'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() => _isLoading = true);

      try {
        // Create transaction object
        final transaction = TransactionModel(
          id: '', // Will be generated by Firestore
          title: _titleController.text.trim(),
          amount: double.parse(_amountController.text),
          type: _selectedType == 'income' ? TransactionType.income : TransactionType.expense,
          categoryId: _selectedCategory,
          walletId: _selectedWallet,
          createdAt: _selectedDate,
          note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        );

        // Save to Firestore
        await FirestoreService.addTransaction(transaction);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('บันทึก${_selectedType == 'income' ? 'รายรับ' : 'รายจ่าย'} ${_titleController.text} สำเร็จ!'),
              backgroundColor: _selectedType == 'income' ? Colors.green : Colors.red,
            ),
          );

          // Clear form
          _titleController.clear();
          _amountController.clear();
          _noteController.clear();
          setState(() {
            _selectedType = 'expense';
            _selectedCategory = _categories.isNotEmpty ? _categories.first.id : '';
            _selectedWallet = _wallets.isNotEmpty ? _wallets.first.id : '';
            _selectedDate = DateTime.now();
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('เกิดข้อผิดพลาด: $e'),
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
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }
}

extension on Category {
  String? get iconValue => null;
}

extension on int {
  toLowerCase() {}
}