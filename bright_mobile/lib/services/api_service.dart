import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/product.dart';
import '../models/order.dart';

import '../models/cartItem.dart';

import 'package:flutter/foundation.dart';

class ApiService {
  // Use 10.0.2.2 for Android Emulator, localhost for iOS simulator/Web, or IP for physical device
  static String get baseUrl {
    return 'http://10.105.238.136:5000/api';
  }

  // ML Color Recommendation backend (Flask on port 5000)
  static String get mlBaseUrl {
    return 'http://10.105.238.136:5000/api';
  }

  /// Send LAB values directly to the ML backend and get dye recommendations.
  /// Flutter extracts LAB locally, so we just send the values — faster & lighter.
  /// Returns the parsed JSON map with `target_lab` and `recommendations`.
  static Future<Map<String, dynamic>> getColorRecommendation(
      double l, double a, double b) async {
    try {
      final uri = Uri.parse('$mlBaseUrl/ml/recommend-lab');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'L': l, 'a': a, 'b': b}),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final body = json.decode(response.body);
        throw Exception(body['error'] ?? 'Recommendation failed');
      }
    } catch (e) {
      throw Exception('Failed to get recommendation: $e');
    }
  }

  static Future<List<Product>> getProducts() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/products'));

      if (response.statusCode == 200) {
        final List<dynamic> body = json.decode(response.body);
        return body.map((json) => Product.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load products: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to connect to backend: $e');
    }
  }

  static Map<String, dynamic>? _currentUser;

  static int get currentUserId => _currentUser != null ? _currentUser!['id'] : 1; // Default to 1 (Admin/Test) if not logged in

  static Future<Map<String, dynamic>> getAdminStats() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/admin/stats'));
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to load admin stats: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to connect to backend: $e');
    }
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': email, 'password': password}),
    );
    if (response.statusCode != 200) {
      throw Exception(json.decode(response.body)['error']);
    }
    _currentUser = json.decode(response.body)['user'];
    return _currentUser!;
  }

  static void logout() {
    _currentUser = null;
  }

  static Future<List<Order>> getOrders() async {
    final userId = currentUserId;
    try {
      final response = await http.get(Uri.parse('$baseUrl/orders?user_id=$userId'));

      if (response.statusCode == 200) {
        final List<dynamic> body = json.decode(response.body);
        return body.map((json) => Order.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load orders: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to connect to backend: $e');
    }
  }

  static Future<int> createOrder(List<CartItem> items, double totalAmount) async {
    final userId = currentUserId;
    
    final orderData = {
      'user_id': userId,
      'total_amount': totalAmount,
      'items': items
          .map((item) => {
                'id': item.product.id,
                'quantity': item.quantity,
                'price': item.product.price
              })
          .toList(),
    };

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(orderData),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to create order: ${response.body}');
      }
      final data = json.decode(response.body);
      return data['order_id'] ?? 0;
    } catch (e) {
      throw Exception('Failed to connect to backend: $e');
    }
  }

  static Future<void> payOrder(dynamic orderId, double amount, String method) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders/$orderId/pay'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'amount': amount, 'method': method}),
      );

      if (response.statusCode != 200) {
        throw Exception('Payment failed: ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to connect to backend: $e');
    }
  }

  static String getInvoiceUrl(dynamic orderId) {
    return '$baseUrl/orders/$orderId/invoice';
  }

  // Get current logged in user
  static Map<String, dynamic>? get currentUser => _currentUser;

  // Login with email+password, then send OTP
  static Future<void> loginAndSendOtp(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login-otp'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': email, 'password': password}),
    );

    if (response.statusCode == 401) {
      throw Exception('Invalid email or password');
    }
    if (response.statusCode != 200) {
      final body = json.decode(response.body);
      throw Exception(body['error'] ?? 'Login failed');
    }
  }

  // OTP Authentication Methods
  static Future<void> sendOtp(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/send-otp'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email}),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to send OTP: ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to send OTP: $e');
    }
  }

  static Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': email, 'otp': otp}),
    );

    if (response.statusCode != 200) {
      final body = json.decode(response.body);
      throw Exception(body['error'] ?? 'Failed to verify OTP');
    }

    final data = json.decode(response.body);
    _currentUser = data['user'];
    return _currentUser!;
  }

  static Future<void> register(String name, String email, String password, String phone, String address) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
        'address': address
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(json.decode(response.body)['error']);
    }
  }

  // Messaging Methods
  static Future<void> sendMessage(int userId, String content, {bool isFromAdmin = false}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/messages'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'sender_id': userId,
        'content': content,
        'is_from_admin': isFromAdmin
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to send message: ${response.body}');
    }
  }

  static Future<List<dynamic>> getMessages(int userId) async {
    final response = await http.get(Uri.parse('$baseUrl/messages/customer/$userId'));
    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    } else {
      throw Exception('Failed to load messages');
    }
  }

  static Future<List<dynamic>> getAdminChats() async {
    final response = await http.get(Uri.parse('$baseUrl/messages/admin/chats'));
    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    } else {
      throw Exception('Failed to load chats');
    }
  }
}
