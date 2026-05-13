import 'package:flutter/material.dart';

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final Color color;
  final String unit;
  final int stockQuantity;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.color,
    required this.unit,
    required this.stockQuantity,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    // Safely convert price
    double parsedPrice = double.parse(json['price'].toString());

    // Safely convert color (VERY IMPORTANT FIX)
    int parsedColor = int.parse(json['color'].toString());

    // Convert to proper 32-bit value
    parsedColor = parsedColor & 0xFFFFFFFF;

    return Product(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: parsedPrice,
      category: json['category'] ?? '',
      color: Color(parsedColor),
      unit: json['unit'] ?? '',
      stockQuantity: int.parse(json['stockQuantity'].toString()),
    );
  }
}