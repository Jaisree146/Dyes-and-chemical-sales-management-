import 'package:bright_mobile/models/product.dart';
import 'package:bright_mobile/screens/product_detail_page.dart';
import 'package:flutter/material.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final Function(Product)? onAddToCart;

  const ProductCard({super.key, required this.product, this.onAddToCart});

  @override
  Widget build(BuildContext context) {
    final isLowStock = product.stockQuantity < 50;
    final isOutOfStock = product.stockQuantity == 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProductDetailPage(product: product, onAddToCart: onAddToCart),
              ),
            );
          },
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Color Preview
                Stack(
                  children: [
                    Hero(
                      tag: 'product-${product.id}',
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: product.color,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: product.color.withOpacity(0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isOutOfStock)
                      Positioned(
                        top: 0, right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE74C3C),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'OUT',
                            style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),

                // Product Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A2B4A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        product.description,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500, height: 1.3),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A2B4A),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '₹${product.price.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '/${product.unit}',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                          ),
                          const Spacer(),
                          // Stock Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isOutOfStock
                                  ? const Color(0xFFFFF0F0)
                                  : isLowStock
                                      ? const Color(0xFFFFF8E1)
                                      : const Color(0xFFE8F8F0),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.inventory_2_rounded,
                                  size: 13,
                                  color: isOutOfStock
                                      ? const Color(0xFFE74C3C)
                                      : isLowStock
                                          ? Colors.orange.shade700
                                          : const Color(0xFF06D6A0),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${product.stockQuantity}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isOutOfStock
                                        ? const Color(0xFFE74C3C)
                                        : isLowStock
                                            ? Colors.orange.shade700
                                            : const Color(0xFF06D6A0),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Add to Cart
                Container(
                  decoration: BoxDecoration(
                    color: isOutOfStock ? Colors.grey.shade200 : const Color(0xFF00B4D8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: Icon(
                      isOutOfStock ? Icons.block_rounded : Icons.add_shopping_cart_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: isOutOfStock
                        ? null
                        : () {
                            if (onAddToCart != null) onAddToCart!(product);
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
