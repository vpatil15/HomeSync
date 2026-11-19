
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ShoppingItem {
  final String id;
  final String name;
  final String subtitle;
  final double price;
  final int cartCount;
  final int iconCodePoint;
  final String addedBy;
  final DateTime? createdAt;

  const ShoppingItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.cartCount,
    required this.iconCodePoint,
    this.addedBy = '',
    this.createdAt,
  });

  IconData get icon => IconData(
    iconCodePoint,
    fontFamily: 'MaterialIcons',
    matchTextDirection: false,
);

  factory ShoppingItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final timestamp = data['createdAt'];

    return ShoppingItem(
      id: doc.id,
      name: data['name'] as String? ?? '',
      subtitle: data['subtitle'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      cartCount: data['cartCount'] as int? ?? 0,
      iconCodePoint: data['iconCodePoint'] as int? ??
          Icons.shopping_basket_outlined.codePoint,
      addedBy: data['addedBy'] as String? ?? '',
      createdAt: timestamp is Timestamp
          ? timestamp.toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'subtitle': subtitle,
      'price': price,
      'cartCount': cartCount,
      'iconCodePoint': iconCodePoint,
      'addedBy': addedBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  ShoppingItem copyWith({
    String? id,
    String? name,
    String? subtitle,
    double? price,
    int? cartCount,
    int? iconCodePoint,
    String? addedBy,
    DateTime? createdAt,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      price: price ?? this.price,
      cartCount: cartCount ?? this.cartCount,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      addedBy: addedBy ?? this.addedBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
