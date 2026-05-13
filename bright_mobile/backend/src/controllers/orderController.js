const pool = require('../config/db');

// Create Order (Customer)
exports.createOrder = async (req, res) => {
  const { items, total_amount, user_id } = req.body;
  if (!items || items.length === 0) return res.status(400).json({ error: 'No items in order' });
  if (!user_id || !total_amount) return res.status(400).json({ error: 'User ID and Total Amount required' });

  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();

    const [orderRes] = await connection.query(
      'INSERT INTO orders (user_id, total_amount, status) VALUES (?, ?, ?)',
      [user_id, total_amount, 'Processing']
    );
    const orderId = orderRes.insertId;

    for (const item of items) {
      await connection.query(
        'INSERT INTO order_items (order_id, product_id, quantity, price_at_time) VALUES (?, ?, ?, ?)',
        [orderId, item.id, item.quantity, item.price]
      );
    }

    await connection.commit();
    res.json({ message: 'Order created', orderId });
  } catch (err) {
    await connection.rollback();
    console.error('Error creating order:', err);
    res.status(500).json({ error: 'Order failed' });
  } finally {
    connection.release();
  }
};

// Get Orders (Admin)
exports.getAllOrders = async (req, res) => {
  // If user_id provided in query (e.g. ?user_id=1), filter by user
  const { user_id, status } = req.query;
  let sql = `
    SELECT o.id, o.created_at as date, o.total_amount, o.status, u.name as customerName
    FROM orders o
    JOIN users u ON o.user_id = u.id
  `;
  const params = [];

  if (user_id) {
    sql += ' WHERE o.user_id = ?';
    params.push(user_id);
  } else if (status) {
    sql += ' WHERE o.status = ?';
    params.push(status);
  }

  sql += ' ORDER BY o.created_at DESC';

  try {
    const [orders] = await pool.query(sql, params);
    
    // Fetch items (N+1 safe enough for MVP)
    for (const order of orders) {
      const [items] = await pool.query(`
        SELECT oi.*, p.name as productName 
        FROM order_items oi 
        JOIN products p ON oi.product_id = p.id 
        WHERE oi.order_id = ?
      `, [order.id]);
      order.items = items;
    }

    res.json(orders);
  } catch (err) {
    console.error('Error fetching orders:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};

// Update Order Status (Manager)
exports.updateOrderStatus = async (req, res) => {
  const { status } = req.body;
  if (!status) return res.status(400).json({ error: 'Status required' });

  try {
    await pool.query('UPDATE orders SET status = ? WHERE id = ?', [status, req.params.id]);
    res.json({ message: 'Order updated' });
  } catch (err) {
    res.status(500).json({ error: 'Server Error' });
  }
};
