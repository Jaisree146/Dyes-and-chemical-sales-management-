-- Database Initialization
DROP DATABASE IF EXISTS bright_traders;
CREATE DATABASE bright_traders;
USE bright_traders;

-- 1. Users & Security Module
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL,
    password VARCHAR(255), -- Added for password-based auth
    name VARCHAR(255),
    phone VARCHAR(20),
    address TEXT,
    role ENUM('customer', 'manager', 'owner') DEFAULT 'customer',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

CREATE TABLE otp_verification (
    email VARCHAR(255) PRIMARY KEY,
    otp_code VARCHAR(6) NOT NULL,
    expires_at DATETIME,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 2. Chemical & Colour Showcase Module
CREATE TABLE categories (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(10, 2) NOT NULL,
    category_id INT,
    color_hex VARCHAR(20), -- For visualization
    unit VARCHAR(20) DEFAULT 'kg',
    stock_quantity INT DEFAULT 0,
    reorder_level INT DEFAULT 50,
    image_url VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
);

-- 3. Order Processing & Payment Flow Module
CREATE TABLE orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    total_amount DECIMAL(10, 2) NOT NULL,
    status ENUM('Processing', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled', 'Rejected') DEFAULT 'Processing',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    price_at_time DECIMAL(10, 2) NOT NULL, -- Snapshot of price
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id)
);

CREATE TABLE payments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    payment_method VARCHAR(50) DEFAULT 'Cash on Delivery',
    transaction_reference VARCHAR(100),
    status ENUM('Pending', 'Completed', 'Failed') DEFAULT 'Pending',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(id)
);

-- 4. AI-Based Colour Mixing Advisor Module (Logs)
CREATE TABLE color_mixing_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    input_image_path VARCHAR(255),
    detected_color_hex VARCHAR(20),
    suggested_formula TEXT, -- JSON or text description of the mix
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Initial Seed Data
INSERT IGNORE INTO categories (name) VALUES ('Pigments'), ('Binders'), ('Additives'), ('Solvents');

INSERT IGNORE INTO users (email, name, role) VALUES 
('admin@brighttraders.com', 'System Admin', 'owner'),
('manager@brighttraders.com', 'Store Manager', 'manager');

-- Sample Products (preserving existing data logic but mapping to new categories if possible, else generic)
INSERT IGNORE INTO products (name, description, price, category_id, color_hex, unit, stock_quantity) VALUES
('Titanium White', 'High-quality white pigment for excellent coverage', 450.00, 1, '#FFFFFF', 'kg', 150),
('Chrome Red', 'Vibrant red pigment with excellent lightfastness', 580.00, 1, '#FF0000', 'kg', 80),
('Ultramarine Blue', 'Deep blue pigment ideal for paints and coatings', 520.00, 1, '#0000FF', 'kg', 120),
('Acrylic Emulsion', 'Premium quality binder for water-based paints', 320.00, 2, '#F5F5F5', 'L', 200),
('Lemon Yellow', 'Bright yellow pigment with high tinting strength', 495.00, 1, '#FFFF00', 'kg', 95),
('Carbon Black', 'Deep black pigment for intense color', 380.00, 1, '#000000', 'kg', 180);
