import 'package:bright_mobile/models/cartItem.dart';
import 'package:bright_mobile/services/api_service.dart';
import 'package:flutter/material.dart';

class CheckoutPage extends StatelessWidget {
  final List<CartItem> cartItems;
  final double totalAmount;

  const CheckoutPage({
    super.key,
    required this.cartItems,
    required this.totalAmount,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FC),
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: const Color(0xFF1A2B4A),
      ),
      body: Column(
        children: [
          // Items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: cartItems.length,
              itemBuilder: (context, index) {
                final item = cartItems[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    title: Text(
                      item.product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A2B4A),
                      ),
                    ),
                    subtitle: Text(
                      '${item.quantity} ${item.product.unit} × ₹${item.product.price}',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    ),
                    trailing: Text(
                      '₹${item.subTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A2B4A),
                        fontSize: 15,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Summary
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _summaryRow('Subtotal', totalAmount),
                const SizedBox(height: 6),
                _summaryRow('Delivery Charges', 0),
                const SizedBox(height: 10),
                Container(height: 1, color: Colors.grey.shade200),
                const SizedBox(height: 10),
                _summaryRow('Total', totalAmount, isTotal: true),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      try {
                        final orderId = await ApiService.createOrder(cartItems, totalAmount);
                        if (context.mounted) {
                          _showPaymentDialog(context, orderId, totalAmount);
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to place order: $e'),
                              backgroundColor: const Color(0xFFE74C3C),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              margin: const EdgeInsets.all(16),
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF06D6A0),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline, size: 20),
                        SizedBox(width: 10),
                        Text('Place Order', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentDialog(BuildContext context, int orderId, double amount) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          bool processing = false;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Payment Simulation'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Choose payment method:'),
                const SizedBox(height: 10),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('UPI / Net Banking'),
                  onTap: () => _processPayment(context, orderId, amount, 'UPI'),
                ),
                ListTile(
                  leading: const Icon(Icons.credit_card),
                  title: const Text('Credit/Debit Card'),
                  onTap: () => _processPayment(context, orderId, amount, 'Card'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _processPayment(BuildContext context, int orderId, double amount, String method) async {
    // Show technical "Processing" state
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await ApiService.payOrder(orderId, amount, method);
      if (context.mounted) {
        Navigator.pop(context); // Close loading
        Navigator.pop(context); // Close payment choice
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            icon: const Icon(Icons.check_circle, color: Colors.green, size: 60),
            title: const Text('Payment Successful'),
            content: const Text('Your order has been confirmed. You can now download the invoice.'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close success dialog
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('Go Home'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Payment simulation failed: $e')));
      }
    }
  }

  Widget _summaryRow(String label, double amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              fontSize: isTotal ? 17 : 14,
              color: isTotal ? const Color(0xFF1A2B4A) : Colors.grey.shade600,
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              fontSize: isTotal ? 20 : 14,
              color: isTotal ? const Color(0xFF1A2B4A) : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}
