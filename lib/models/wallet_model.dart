import 'package:cloud_firestore/cloud_firestore.dart';

class Wallet {
  final String id;
  final String name;
  final double balance;
  final String color;
  final String icon;
  final DateTime createdAt;

  Wallet({
    required this.id,
    required this.name,
    required this.balance,
    required this.color,
    required this.icon,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'balance': balance,
      'color': color,
      'icon': icon,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory Wallet.fromMap(Map<String, dynamic> map, String id) {
    return Wallet(
      id: id,
      name: map['name'] ?? '',
      balance: (map['balance'] ?? 0.0).toDouble(),
      color: map['color'] ?? 'teal',
      icon: map['icon'] ?? 'account_balance_wallet',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Wallet copyWith({
    String? id,
    String? name,
    double? balance,
    String? color,
    String? icon,
    DateTime? createdAt,
  }) {
    return Wallet(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}