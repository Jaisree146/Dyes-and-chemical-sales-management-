CREATE DATABASE IF NOT EXISTS bright_traders;

USE bright_traders;

CREATE TABLE IF NOT EXISTS products (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  price DECIMAL(10, 2) NOT NULL,
  category VARCHAR(100),
  color BIGINT,
  unit VARCHAR(20),
  stock_quantity INT,
  reorder_level INT DEFAULT 50
);

CREATE TABLE IF NOT EXISTS orders (
  id INT AUTO_INCREMENT PRIMARY KEY,
  date DATETIME DEFAULT CURRENT_TIMESTAMP,
  amount DECIMAL(10, 2) NOT NULL,
  status VARCHAR(50) DEFAULT 'Pending',
  user_email VARCHAR(255) -- Linked to the user
);

CREATE TABLE IF NOT EXISTS order_items (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT,
  product_id INT,
  quantity INT,
  price DECIMAL(10, 2),
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (product_id) REFERENCES products(id)
);

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  email VARCHAR(255) UNIQUE NOT NULL,
  name VARCHAR(255),
  phone VARCHAR(20),
  address TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS otp_verification (
  email VARCHAR(255) PRIMARY KEY,
  otp_code VARCHAR(6) NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Sample Data (Preserving existing logic)
INSERT IGNORE INTO products (name, description, price, category, color, unit, stock_quantity) VALUES
('Titanium White', 'High-quality white pigment for excellent coverage', 450.00, 'Pigments', 4294967295, 'kg', 150),
('Chrome Red', 'Vibrant red pigment with excellent lightfastness', 580.00, 'Pigments', 4294198070, 'kg', 80),
('Ultramarine Blue', 'Deep blue pigment ideal for paints and coatings', 520.00, 'Pigments', 4278190335, 'kg', 120),
('Acrylic Emulsion', 'Premium quality binder for water-based paints', 320.00, 'Binders', 4292664551, 'L', 200),
('Lemon Yellow', 'Bright yellow pigment with high tinting strength', 495.00, 'Pigments', 4294961920, 'kg', 95),
('Carbon Black', 'Deep black pigment for intense color', 380.00, 'Pigments', 4278190080, 'kg', 180);
