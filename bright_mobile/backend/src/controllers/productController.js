const pool = require('../config/db');

// List Products
exports.getAllProducts = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT p.*, c.name as category_name 
      FROM products p 
      LEFT JOIN categories c ON p.category_id = c.id
    `);
    
    // Transform for frontend
    const products = rows.map(p => ({
      id: p.id,
      name: p.name,
      description: p.description,
      price: p.price,
      category: p.category_name || 'Uncategorized',
      // Convert HEX string (e.g. #FFFFFF) to ARGB int for Flutter (e.g. 0xFFFFFFFF)
      // Remove #, add FF alpha, parse to decimal
      color: parseInt('FF' + (p.color_hex || '#CCCCCC').replace('#', ''), 16),
      unit: p.unit,
      stockQuantity: p.stock_quantity
    }));

    res.json(products);
  } catch (err) {
    console.error('Error fetching products:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};

// Get Product by ID
exports.getProductById = async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM products WHERE id = ?', [req.params.id]);
    if (rows.length === 0) return res.status(404).json({ error: 'Product not found' });
    res.json(rows[0]);
  } catch (err) {
    console.error('Error fetching product:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};

// Create Product (Manager only)
exports.createProduct = async (req, res) => {
  const { name, description, price, category_id, color_hex, unit, stock_quantity } = req.body;
  
  if (!name || !price) {
    return res.status(400).json({ error: 'Name and Price are required' });
  }

  try {
    const [result] = await pool.query(
      'INSERT INTO products (name, description, price, category_id, color_hex, unit, stock_quantity) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [name, description, price, category_id, color_hex, unit, stock_quantity]
    );
    res.json({ message: 'Product created', id: result.insertId });
  } catch (err) {
    console.error('Error creating product:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};

// Update Stock (Manager only)
exports.updateStock = async (req, res) => {
  const { stockQuantity } = req.body;
  if (stockQuantity === undefined) return res.status(400).json({ error: 'Stock Quantity required' });

  try {
    await pool.query('UPDATE products SET stock_quantity = ? WHERE id = ?', [stockQuantity, req.params.id]);
    res.json({ message: 'Stock updated' });
  } catch (err) {
    console.error('Error updating stock:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};
