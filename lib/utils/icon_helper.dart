
// ============================================
// 1. สร้างไฟล์ lib/utils/icon_helper.dart
// ============================================

import 'package:flutter/material.dart';

class IconHelper {
  // Map ของ codePoint -> IconData (const) สำหรับ Category Icons
  static const Map<int, IconData> categoryIcons = {
    58751: Icons.restaurant,              // 0xe57f
    58681: Icons.directions_car,          // 0xe539
    57388: Icons.movie,                   // 0xe02c
    59942: Icons.shopping_bag,            // 0xea26
    58696: Icons.local_hospital,          // 0xe548
    57895: Icons.attach_money,            // 0xe227
    59641: Icons.work,                    // 0xe8f9
    59621: Icons.trending_up,             // 0xe8e5
  };

  // Map ของ codePoint -> IconData (const) สำหรับ Wallet Icons
  static const Map<int, IconData> walletIcons = {
    59470: Icons.account_balance_wallet,  // 0xe84e
    57460: Icons.wallet,                  // 0xe074 (ถ้ามี)
    58286: Icons.credit_card,             // 0xe3ce
    59389: Icons.savings,                 // 0xe7eb
    57625: Icons.account_balance,         // 0xe125
    58727: Icons.local_atm,               // 0xe567
  };

  // ฟังก์ชันหลักสำหรับ Category Icons
  static IconData getCategoryIcon(String? iconStr) {
    if (iconStr == null || iconStr.isEmpty) {
      return Icons.category;
    }

    // ลองแปลงเป็นตัวเลข
    final codePoint = int.tryParse(iconStr);
    if (codePoint != null) {
      return categoryIcons[codePoint] ?? Icons.category;
    }

    // ถ้าเป็นชื่อ icon
    return _getCategoryIconFromName(iconStr);
  }

  // ฟังก์ชันหลักสำหรับ Wallet Icons
  static IconData getWalletIcon(String? iconStr) {
    if (iconStr == null || iconStr.isEmpty) {
      return Icons.account_balance_wallet;
    }

    // ลองแปลงเป็นตัวเลข
    final codePoint = int.tryParse(iconStr);
    if (codePoint != null) {
      // ลองหาใน walletIcons ก่อน
      if (walletIcons.containsKey(codePoint)) {
        return walletIcons[codePoint]!;
      }
      // ถ้าไม่เจอ ลองหาใน categoryIcons
      if (categoryIcons.containsKey(codePoint)) {
        return categoryIcons[codePoint]!;
      }
      // ถ้าไม่เจอเลย ใช้ default
      return Icons.account_balance_wallet;
    }

    // ถ้าเป็นชื่อ icon
    return _getWalletIconFromName(iconStr);
  }

  // Helper: แปลงชื่อเป็น Category Icon
  static IconData _getCategoryIconFromName(String name) {
    switch (name.toLowerCase()) {
      case 'restaurant':
      case 'food':
        return Icons.restaurant;
      case 'directions_car':
      case 'car':
      case 'transport':
        return Icons.directions_car;
      case 'movie':
      case 'entertainment':
        return Icons.movie;
      case 'shopping_bag':
      case 'shopping':
        return Icons.shopping_bag;
      case 'local_hospital':
      case 'health':
        return Icons.local_hospital;
      case 'attach_money':
      case 'money':
      case 'salary':
        return Icons.attach_money;
      case 'work':
      case 'freelance':
        return Icons.work;
      case 'trending_up':
      case 'investment':
        return Icons.trending_up;
      default:
        return Icons.category;
    }
  }

  // Helper: แปลงชื่อเป็น Wallet Icon
  static IconData _getWalletIconFromName(String name) {
    switch (name.toLowerCase()) {
      case 'account_balance_wallet':
      case 'wallet':
        return Icons.account_balance_wallet;
      case 'credit_card':
      case 'card':
        return Icons.credit_card;
      case 'savings':
        return Icons.savings;
      case 'account_balance':
      case 'bank':
        return Icons.account_balance;
      case 'local_atm':
      case 'atm':
        return Icons.local_atm;
      default:
        return Icons.account_balance_wallet;
    }
  }

  // ฟังก์ชันแปลง IconData กลับเป็น String (สำหรับบันทึก)
  static String iconToString(IconData icon) {
    return icon.codePoint.toString();
  }
}