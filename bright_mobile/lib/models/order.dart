import 'package:flutter/material.dart';

class OrderItem {
  final String productName;
  final int quantity;
  final double price;

  OrderItem({
    required this.productName,
    required this.quantity,
    required this.price,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      productName: json['productName'] ?? json['name'] ?? 'Unknown',
      quantity: json['quantity'] ?? 1,
      price: (json['price'] is String)
          ? double.parse(json['price'])
          : (json['price'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class Order {
  final String id;
  final String date;
  final double amount;
  final String status;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.date,
    required this.amount,
    required this.status,
    required this.items,
  });

  Color get statusColor {
    switch (status.toLowerCase()) {
      case 'delivered':
        return Colors.green;
      case 'in transit':
      case 'shipped':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'approved':
        return Colors.teal;
      case 'rejected':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    var list = json['items'] as List? ?? [];
    List<OrderItem> itemsList = list.map((i) => OrderItem.fromJson(i)).toList();

    return Order(
      id: json['id'].toString(),
      date: json['date']?.toString() ?? json['created_at']?.toString() ?? '',
      amount: (json['total_amount'] is String)
          ? double.parse(json['total_amount'])
          : (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'pending',
      items: itemsList,
    );
  }
}