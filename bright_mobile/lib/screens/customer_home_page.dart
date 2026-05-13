import 'package:bright_mobile/models/product.dart';
import 'package:bright_mobile/models/UserProfile.dart';
import 'package:flutter/material.dart';
import 'package:bright_mobile/screens/product_catalog_page.dart';
import 'package:bright_mobile/screens/order_history_page.dart';
import 'package:bright_mobile/screens/profilepage.dart';
import 'package:bright_mobile/screens/cart_page.dart';
import 'package:bright_mobile/screens/chat_page.dart';
import 'package:bright_mobile/screens/color_mix_page.dart';
import 'package:bright_mobile/services/api_service.dart';

class CustomerHomePage extends StatefulWidget {
  const CustomerHomePage({super.key});

  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage> {
  int _selectedIndex = 0;
  final List<Product> _cart = [];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _getSelectedPage() {
    switch (_selectedIndex) {
      case 0:
        return ProductCatalogPage(
          onAddToCart: (product) {
            setState(() {
              _cart.add(product);
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${product.name} added to cart')),
                  ],
                ),
                duration: const Duration(seconds: 2),
                backgroundColor: const Color(0xFF06D6A0),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.all(16),
              ),
            );
          },
        );
      case 1:
        return const OrderHistoryPage();
      case 2:
        return const ChatPage();
      case 3:
        final userData = ApiService.currentUser;
        return ProfilePage(
          user: userData != null
              ? UserProfile.fromJson(userData)
              : UserProfile(
                  id: 0,
                  name: 'Guest',
                  email: 'Not logged in',
                  phone: '',
                  role: 'customer',
                  businessName: '',
                  address: '',
                ),
        );
      default:
        return const ProductCatalogPage();
    }
  }

  String get _pageTitle {
    switch (_selectedIndex) {
      case 0: return 'Products';
      case 1: return 'My Orders';
      case 2: return 'Help Support';
      case 3: return 'Profile';
      default: return 'Bright Traders';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1A2B4A),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF00B4D8).withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.science_rounded, size: 22, color: Color(0xFF00B4D8)),
            ),
            const SizedBox(width: 12),
            Text(
              _pageTitle,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 19,
                letterSpacing: 0.3,
                color: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          // Color Mix
          Container(
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: IconButton(
              icon: const Icon(Icons.palette_rounded, size: 22),
              tooltip: "Color Detector",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ExactColorPage()),
                );
              },
            ),
          ),
          // Cart
          Stack(
            children: [
              Container(
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined, size: 22),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CartPage(cart: _cart)),
                    );
                  },
                ),
              ),
              if (_cart.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: Color(0xFF00B4D8),
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                    child: Text(
                      '${_cart.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: _getSelectedPage(),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: const Color(0xFF1A2B4A),
          unselectedItemColor: Colors.grey.shade400,
          selectedFontSize: 12,
          unselectedFontSize: 11,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          backgroundColor: Colors.transparent,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront_rounded),
              label: 'Products',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: 'Orders',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              activeIcon: Icon(Icons.chat_bubble_rounded),
              label: 'Help',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
