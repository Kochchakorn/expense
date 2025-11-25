import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../models/category_model.dart';
import '../models/budget_model.dart';

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static String? get _userId => FirebaseAuth.instance.currentUser?.uid;
  
  // Collections
  static CollectionReference get _users => _db.collection('users');
  static CollectionReference get _transactions => _db.collection('transactions');
  static CollectionReference get _wallets => _db.collection('wallets');
  static CollectionReference get _categories => _db.collection('categories');
  static CollectionReference get _budgets => _db.collection('budgets');

  // === USER MANAGEMENT ===
  
  static Future<void> createUserProfile(User user) async {
    if (_userId == null) {
      print('Error: No user ID available for createUserProfile');
      return;
    }
    
    print('Creating user profile for user ID: $_userId');
    
    // Check if user profile already exists
    final userDoc = await _users.doc(_userId).get();
    print('User document exists: ${userDoc.exists}');
    
    final data = {
      'uid': user.uid,
      'email': user.email,
      'displayName': user.displayName ?? 'ผู้ใช้',
      'lastLogin': FieldValue.serverTimestamp(),
    };
    
    if (!userDoc.exists) {
      data['createdAt'] = FieldValue.serverTimestamp();
      print('Adding createdAt timestamp for new user');
    }
    
    await _users.doc(_userId).set(data, SetOptions(merge: true));
    print('User profile saved successfully');
    
    // Always ensure default data exists
    await ensureDefaultData();
  }
  
  static Future<void> ensureDefaultData() async {
    if (_userId == null) {
      print('Error: No user ID available for ensureDefaultData');
      return;
    }
    
    print('Ensuring default data for user: $_userId');
    
    // Check and create default wallet if not exists
    final walletSnapshot = await _wallets.where('userId', isEqualTo: _userId).limit(1).get();
    print('Found ${walletSnapshot.docs.length} existing wallets');
    if (walletSnapshot.docs.isEmpty) {
      print('Creating default wallet...');
      await createDefaultWallet();
      print('Default wallet created');
    }
    
    // Check and create default categories if not exists
    final categorySnapshot = await _categories.where('userId', isEqualTo: _userId).limit(1).get();
    print('Found ${categorySnapshot.docs.length} existing categories');
    if (categorySnapshot.docs.isEmpty) {
      print('Creating default categories...');
      await createDefaultCategories();
      print('Default categories created');
    }
  }
  
  static Future<void> updateLastLogin() async {
    if (_userId == null) return;
    
    await _users.doc(_userId).update({
      'lastLogin': FieldValue.serverTimestamp(),
    });
  }

  // === WALLET MANAGEMENT ===
  
  static Future<void> createDefaultWallet() async {
    if (_userId == null) return;
    
    final wallet = Wallet(
      id: 'main_wallet',
      name: 'กระเป๋าหลัก',
      balance: 0.0,
      color: Colors.teal.value.toString(),
      icon: Icons.account_balance_wallet.codePoint.toString(),
      createdAt: DateTime.now(),
    );
    
    final walletData = wallet.toMap();
    walletData['userId'] = _userId;
    
    await _wallets.doc('${_userId}_main_wallet').set(walletData);
  }
  
  static Future<List<Wallet>> getWallets() async {
    if (_userId == null) {
      print('Error: No user ID available for getWallets');
      return [];
    }
    
    try {
      print('Fetching wallets for user: $_userId');
      final snapshot = await _wallets
          .where('userId', isEqualTo: _userId)
          .get();
      
      print('Found ${snapshot.docs.length} wallet documents');
      final wallets = snapshot.docs.map((doc) {
        print('Wallet document ID: ${doc.id}, data: ${doc.data()}');
        return Wallet.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
      
      return wallets;
    } catch (e) {
      print('Error fetching wallets: $e');
      return [];
    }
  }
  
  static Future<void> addWallet(Wallet wallet) async {
    if (_userId == null) return;
    
    final walletData = wallet.toMap();
    walletData['userId'] = _userId;
    
    // Generate a unique document ID
    String documentId;
    if (wallet.id.isEmpty || wallet.id == '') {
      // Generate a new ID if wallet.id is empty
      documentId = '${_userId}_${DateTime.now().millisecondsSinceEpoch}';
    } else if (wallet.id.startsWith(_userId!)) {
      // If wallet.id already contains userId, use it directly
      documentId = wallet.id;
    } else {
      // Add userId prefix to wallet.id
      documentId = '${_userId}_${wallet.id}';
    }
    
    print('Adding wallet with document ID: $documentId');
    await _wallets.doc(documentId).set(walletData);
  }
  
  static Future<void> updateWallet(Wallet wallet) async {
    if (_userId == null) return;
    
    // Use the wallet.id directly as it already contains the full document ID
    print('Updating wallet with ID: ${wallet.id}');
    try {
      await _wallets.doc(wallet.id).update(wallet.toMap());
      print('Wallet updated successfully');
    } catch (e) {
      print('Error updating wallet: $e');
      // If the document doesn't exist, create it
      final walletData = wallet.toMap();
      walletData['userId'] = _userId;
      await _wallets.doc(wallet.id).set(walletData);
      print('Wallet created instead of updated');
    }
  }
  
  static Future<void> deleteWallet(String walletId) async {
    if (_userId == null) return;
    
    // Use the walletId directly as it already contains the full document ID
    print('Deleting wallet with ID: $walletId');
    await _wallets.doc(walletId).delete();
  }

  // === TRANSACTION MANAGEMENT ===
  
  static Future<List<TransactionModel>> getWalletTransactions(String walletId, {int limit = 10}) async {
    if (_userId == null) return [];
    
    try {
      print('Fetching transactions for wallet: $walletId');
      final snapshot = await _transactions
          .where('userId', isEqualTo: _userId)
          .where('walletId', isEqualTo: walletId)
          .limit(limit)
          .get();
      
      print('Found ${snapshot.docs.length} transactions for wallet $walletId');
      return snapshot.docs.map((doc) => TransactionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
    } catch (e) {
      print('Error fetching wallet transactions: $e');
      return [];
    }
  }
  
  static Future<void> addTransaction(TransactionModel transaction) async {
    if (_userId == null) return;
    
    final transactionData = transaction.toMap();
    transactionData['userId'] = _userId;
    
    await _transactions.add(transactionData);
    
    // Update wallet balance
    await _updateWalletBalance(transaction.walletId, transaction.amount, transaction.type);
  }
  
  static Future<List<TransactionModel>> getTransactions({
    String? walletId,
    String? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
  }) async {
    if (_userId == null) return [];
    
    try {
      Query query = _transactions
          .where('userId', isEqualTo: _userId);
      
      if (walletId != null) {
        query = query.where('walletId', isEqualTo: walletId);
      }
      
      if (categoryId != null) {
        query = query.where('categoryId', isEqualTo: categoryId);
      }
      
      if (startDate != null) {
        query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      
      if (endDate != null) {
        query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }
      
      query = query.limit(limit);
      
      final snapshot = await query.get();
      
      return snapshot.docs.map((doc) => TransactionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
    } catch (e) {
      return [];
    }
  }
  
  static Future<void> updateTransaction(TransactionModel transaction) async {
    if (_userId == null) return;
    
    // Get old transaction first
    final doc = await _transactions.doc(transaction.id).get();
    if (!doc.exists) return;
    
    final oldTransaction = TransactionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    
    // Update transaction
    await _transactions.doc(transaction.id).update(transaction.toMap());
    
    // Revert old transaction effect on wallet
    await _updateWalletBalance(
      oldTransaction.walletId, 
      -oldTransaction.amount, 
      oldTransaction.type,
    );
    
    // Apply new transaction effect on wallet
    await _updateWalletBalance(
      transaction.walletId, 
      transaction.amount, 
      transaction.type,
    );
  }
  
  static Future<void> deleteTransaction(String transactionId) async {
    if (_userId == null) return;
    
    // Get transaction first
    final doc = await _transactions.doc(transactionId).get();
    if (!doc.exists) return;
    
    final transaction = TransactionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    
    // Delete transaction
    await _transactions.doc(transactionId).delete();
    
    // Revert transaction effect on wallet
    await _updateWalletBalance(
      transaction.walletId, 
      -transaction.amount, 
      transaction.type,
    );
  }
  
  static Future<void> _updateWalletBalance(String walletId, double amount, TransactionType type) async {
    if (_userId == null) return;
    
    // Use walletId directly as it should already contain the full document ID
    print('Updating wallet balance for wallet ID: $walletId');
    final walletDoc = _wallets.doc(walletId);
    
    final increment = type == TransactionType.income ? amount : -amount;
    
    try {
      await walletDoc.update({
        'balance': FieldValue.increment(increment),
      });
      print('Wallet balance updated successfully');
    } catch (e) {
      print('Error updating wallet balance: $e');
      // If wallet doesn't exist, we should not create it here, just log the error
    }
  }

  // === CATEGORY MANAGEMENT ===
  
  static Future<void> createDefaultCategories() async {
    if (_userId == null) return;
    
    final defaultCategories = [
      Category(id: 'food', name: 'อาหาร', icon: Icons.restaurant.codePoint.toString(), color: Colors.red.value.toString()),
      Category(id: 'transport', name: 'เดินทาง', icon: Icons.directions_car.codePoint.toString(), color: Colors.blue.value.toString()),
      Category(id: 'entertainment', name: 'บันเทิง', icon: Icons.movie.codePoint.toString(), color: Colors.purple.value.toString()),
      Category(id: 'shopping', name: 'ของใช้', icon: Icons.shopping_bag.codePoint.toString(), color: Colors.orange.value.toString()),
      Category(id: 'health', name: 'สุขภาพ', icon: Icons.local_hospital.codePoint.toString(), color: Colors.green.value.toString()),
      Category(id: 'salary', name: 'เงินเดือน', icon: Icons.attach_money.codePoint.toString(), color: Colors.teal.value.toString()),
      Category(id: 'freelance', name: 'งานพิเศษ', icon: Icons.work.codePoint.toString(), color: Colors.blue.value.toString()),
      Category(id: 'investment', name: 'การลงทุน', icon: Icons.trending_up.codePoint.toString(), color: Colors.green.value.toString()),
    ];
    
    for (final category in defaultCategories) {
      final categoryData = category.toMap();
      categoryData['userId'] = _userId;
      
      await _categories.doc('${_userId}_${category.id}').set(categoryData, SetOptions(merge: true));
    }
  }
  
  static Future<List<Category>> getCategories() async {
    if (_userId == null) return [];
    
    try {
      final snapshot = await _categories
          .where('userId', isEqualTo: _userId)
          .get();
      
      return snapshot.docs.map((doc) => Category.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
    } catch (e) {
      return [];
    }
  }
  
  static Future<void> addCategory(Category category) async {
    if (_userId == null) return;
    
    final categoryData = category.toMap();
    categoryData['userId'] = _userId;
    
    await _categories.doc('${_userId}_${category.id}').set(categoryData);
  }

  // === BUDGET MANAGEMENT ===
  
  static Future<List<Budget>> getBudgets() async {
    if (_userId == null) return [];
    
    try {
      final snapshot = await _budgets
          .where('userId', isEqualTo: _userId)
          .get();
      
      return snapshot.docs.map((doc) => Budget.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
    } catch (e) {
      return [];
    }
  }
  
  static Future<void> addBudget(Budget budget) async {
    if (_userId == null) return;
    
    final budgetData = budget.toMap();
    budgetData['userId'] = _userId;
    
    await _budgets.add(budgetData);
  }
  
  static Future<void> updateBudget(Budget budget) async {
    if (_userId == null) return;
    
    await _budgets.doc(budget.id).update(budget.toMap());
  }
  
  static Future<void> deleteBudget(String budgetId) async {
    if (_userId == null) return;
    
    await _budgets.doc(budgetId).delete();
  }

  // === STATISTICS ===
  
  static Future<Map<String, double>> getCategoryStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (_userId == null) return {};
    
    try {
      Query query = _transactions.where('userId', isEqualTo: _userId);
      
      if (startDate != null) {
        query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      
      if (endDate != null) {
        query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }
      
      final snapshot = await query.get();
      
      final Map<String, double> stats = {};
      
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final categoryId = data['categoryId'] as String;
        final amount = (data['amount'] as num).toDouble();
        final type = data['type'] as String;
        
        if (type == 'expense') {
          stats[categoryId] = (stats[categoryId] ?? 0.0) + amount;
        }
      }
      
      return stats;
    } catch (e) {
      return {};
    }
  }
}