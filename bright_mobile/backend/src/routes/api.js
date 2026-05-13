const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');
const productController = require('../controllers/productController');
const orderController = require('../controllers/orderController');

// Auth Routes
router.post('/auth/send-otp', authController.sendOTP);
router.post('/auth/verify-otp', authController.verifyOTP);
// New Auth
router.post('/auth/register', authController.register);
router.post('/auth/login', authController.login);
router.post('/auth/login-otp', authController.loginWithPasswordOtp);

// Customer Management Routes
router.get('/customers', authController.getAllCustomers);
router.get('/customers/:id/orders', authController.getCustomerOrders);

// Product Routes
router.get('/products', productController.getAllProducts);
router.get('/products/:id', productController.getProductById);
// Admin only routes would need middleware, skipping for simplicity in this turn
router.post('/products', productController.createProduct);
router.put('/products/:id/stock', productController.updateStock);

// Order Routes
router.post('/orders', orderController.createOrder);
router.get('/orders', orderController.getAllOrders); // Supports ?user_id=1
router.put('/orders/:id/status', orderController.updateOrderStatus);

// Admin Routes (Quick Stats)
router.get('/admin/stats', async (req, res) => {
  // Simple aggregation
  try {
    const [orders] = await require('../config/db').query("SELECT COUNT(*) as count FROM orders WHERE status = 'Processing'");
    const [revenue] = await require('../config/db').query("SELECT SUM(total_amount) as total FROM orders WHERE status != 'Rejected'");
    res.json({
      pendingOrders: orders[0].count,
      totalRevenue: revenue[0].total || 0
    });
  } catch (err) {
    res.status(500).json({ error: 'Server Error' });
  }
});

module.exports = router;
