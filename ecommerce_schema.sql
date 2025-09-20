-- ecommerce_schema.sql
-- E-Commerce Database Schema (MySQL / InnoDB)
-- Contains: CREATE DATABASE, CREATE TABLEs, constraints, relationships

DROP DATABASE IF EXISTS ecommerce_db;
CREATE DATABASE ecommerce_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ecommerce_db;

-- ===================================================================
-- 1) Users (customers)
-- 1:N -> Addresses
-- 1:N -> Orders
-- 1:N -> Reviews
-- ===================================================================
CREATE TABLE users (
    user_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL, -- store salted hash, not plaintext
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    phone VARCHAR(30),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX (email)
) ENGINE=InnoDB;

-- ===================================================================
-- 2) Addresses (multiple addresses per user)
-- ===================================================================
CREATE TABLE addresses (
    address_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id INT UNSIGNED NOT NULL,
    label VARCHAR(50), -- e.g., "Home", "Work"
    line1 VARCHAR(255) NOT NULL,
    line2 VARCHAR(255),
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100) NOT NULL,
    is_default BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX (user_id)
) ENGINE=InnoDB;

-- ===================================================================
-- 3) Categories (hierarchical via optional parent_id)
-- ===================================================================
CREATE TABLE categories (
    category_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(120) NOT NULL UNIQUE,
    parent_id INT UNSIGNED NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (parent_id) REFERENCES categories(category_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ===================================================================
-- 4) Products
-- 1:N -> Reviews
-- M:N -> categories (product_categories)
-- 1:1 -> inventory (or separate warehouses; here a simple inventory table)
-- ===================================================================
CREATE TABLE products (
    product_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    sku VARCHAR(64) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL, -- base price
    active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ===================================================================
-- 5) Product <-> Category many-to-many
-- ===================================================================
CREATE TABLE product_categories (
    product_id INT UNSIGNED NOT NULL,
    category_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (product_id, category_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ===================================================================
-- 6) Inventory (simple single-warehouse model)
-- 1:1 or 1:N depending on design. Here one row per product
-- ===================================================================
CREATE TABLE inventory (
    product_id INT UNSIGNED PRIMARY KEY,
    quantity INT UNSIGNED NOT NULL DEFAULT 0,
    reorder_level INT UNSIGNED DEFAULT 0,
    last_restock TIMESTAMP NULL,
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ===================================================================
-- 7) Orders
-- 1:N -> Order Items
-- Orders reference user and shipping/billing addresses
-- ===================================================================
CREATE TABLE orders (
    order_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id INT UNSIGNED NOT NULL,
    order_status ENUM('pending','processing','paid','shipped','completed','cancelled','refunded') DEFAULT 'pending',
    total_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00, -- cached total at time of order
    currency VARCHAR(10) DEFAULT 'USD',
    shipping_address_id INT UNSIGNED,
    billing_address_id INT UNSIGNED,
    placed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    FOREIGN KEY (shipping_address_id) REFERENCES addresses(address_id) ON DELETE SET NULL,
    FOREIGN KEY (billing_address_id) REFERENCES addresses(address_id) ON DELETE SET NULL,
    INDEX (user_id),
    INDEX (placed_at)
) ENGINE=InnoDB;

-- ===================================================================
-- 8) Order Items (many items per order) - composite PK (order_id, product_id)
--   This models the many-to-many between orders and products with extra attributes
-- ===================================================================
CREATE TABLE order_items (
    order_id BIGINT UNSIGNED NOT NULL,
    product_id INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL DEFAULT 1,
    unit_price DECIMAL(10,2) NOT NULL, -- price at purchase time
    discount DECIMAL(10,2) DEFAULT 0.00,
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ===================================================================
-- 9) Payments (1:N: an order may have multiple payment attempts / transactions)
-- ===================================================================
CREATE TABLE payments (
    payment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    order_id BIGINT UNSIGNED NOT NULL,
    provider VARCHAR(100), -- e.g., stripe, paypal
    provider_transaction_id VARCHAR(255),
    amount DECIMAL(12,2) NOT NULL,
    currency VARCHAR(10) DEFAULT 'USD',
    status ENUM('initiated','succeeded','failed','refunded') DEFAULT 'initiated',
    processed_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    INDEX (order_id),
    INDEX (status)
) ENGINE=InnoDB;

-- ===================================================================
-- 10) Product Reviews (user can review a product)
-- ===================================================================
CREATE TABLE reviews (
    review_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    product_id INT UNSIGNED NOT NULL,
    user_id INT UNSIGNED NULL,
    rating TINYINT UNSIGNED NOT NULL CHECK (rating >= 1 AND rating <= 5),
    title VARCHAR(255),
    body TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ===================================================================
-- 11) Optional: wishlists or carts (simple example)
-- Many users can have many wishlist entries (user_id, product_id)
-- ===================================================================
CREATE TABLE wishlists (
    user_id INT UNSIGNED NOT NULL,
    product_id INT UNSIGNED NOT NULL,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, product_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ===================================================================
-- Useful Views (optional) - e.g., order summary view
-- ===================================================================
DROP VIEW IF EXISTS vw_order_summary;
CREATE VIEW vw_order_summary AS
SELECT
  o.order_id,
  o.user_id,
  u.email,
  COUNT(oi.product_id) AS items_count,
  o.total_amount,
  o.order_status,
  o.placed_at
FROM orders o
JOIN users u ON u.user_id = o.user_id
LEFT JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id;

-- INITIAL DATA FOR TESTING
-- === Sample Users ===
INSERT INTO users (email, password_hash, first_name, last_name, phone)
VALUES 
('bellosodeeq87@gmail.com','hashed_pwd1','Sodeeq','Bello','+2347038780920'),
('bob@example.com','hashed_pwd2','Bob','Brown','+2347022222222');

-- === Sample Addresses ===
INSERT INTO addresses (user_id, label, line1, city, state, postal_code, country, is_default)
VALUES
(1,'Home','9 Bola Dada Avenue, Yawiri Street','Ibadan','Ibadan','200103','Nigeria',TRUE),
(2,'Office','24 Industrial Road','Abuja','FCT','900001','Nigeria',TRUE);

-- === Categories ===
INSERT INTO categories (name, slug) VALUES
('Electronics','electronics'),
('Fashion','fashion');

-- === Products ===
INSERT INTO products (sku, name, description, price)
VALUES
('SKU-1001','Smartphone','Latest Android smartphone',250.00),
('SKU-1002','Laptop','15-inch laptop with 8GB RAM',750.00),
('SKU-2001','T-Shirt','Cotton T-shirt',20.00);

-- === Product-Category relationships ===
INSERT INTO product_categories (product_id, category_id) VALUES
(1,1), -- Smartphone -> Electronics
(2,1), -- Laptop -> Electronics
(3,2); -- T-Shirt -> Fashion

-- === Inventory ===
INSERT INTO inventory (product_id, quantity, reorder_level)
VALUES
(1,100,10),
(2,50,5),
(3,200,20);

-- === Orders ===
INSERT INTO orders (user_id, order_status, total_amount, shipping_address_id, billing_address_id)
VALUES
(1,'paid',270.00,1,1),  -- Sodeeq's order
(2,'pending',750.00,2,2); -- Bob's order

-- === Order Items ===
INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount)
VALUES
(1,1,1,250.00,0.00),   -- Smartphone
(1,3,1,20.00,0.00),    -- T-Shirt
(2,2,1,750.00,0.00);   -- Laptop

-- === Payments ===
INSERT INTO payments (order_id, provider, provider_transaction_id, amount, status)
VALUES
(1,'Paystack','TXN001',270.00,'succeeded'),
(2,'Flutterwave','TXN002',750.00,'initiated');

-- === Reviews ===
INSERT INTO reviews (product_id, user_id, rating, title, body)
VALUES
(1,1,5,'Amazing phone','Fast, good battery life'),
(2,2,4,'Solid laptop','Good value for money');

-- === Wishlist ===
INSERT INTO wishlists (user_id, product_id) VALUES
(1,2), -- Sodeeq wants Laptop
(2,1); -- Bob wants Smartphone

-- MORE DATA
-- === Sample Users (10 users) ===
INSERT INTO users (email, password_hash, first_name, last_name, phone) VALUES
('alice@example.com','hashed_pwd011','Alice','Anderson','+2347011111111'),
('khadijah@example.com','hashed_pwd022','Khadijah','Mustapha','+23470222222'),
('charlie@example.com','hashed_pwd3','Charlie','Clark','+2347033333333'),
('diana@example.com','hashed_pwd4','Diana','Dawson','+2347044444444'),
('emeka@example.com','hashed_pwd5','Emeka','Eze','+2347055555555'),
('fatima@example.com','hashed_pwd6','Fatima','Farouk','+2347066666666'),
('george@example.com','hashed_pwd7','George','Gideon','+2347077777777'),
('hannah@example.com','hashed_pwd8','Hannah','Hassan','+2347088888888'),
('ibrahim@example.com','hashed_pwd9','Ibrahim','Isa','+2347099999999'),
('jane@example.com','hashed_pwd10','Jane','Johnson','+2347010101010')
ON DUPLICATE KEY UPDATE 
password_hash=VALUES(password_hash),
first_name=VALUES(first_name),
last_name=VALUES(last_name),
phone=VALUES(phone);

-- === Sample Addresses (10 addresses) ===
INSERT INTO addresses (user_id, label, line1, city, state, postal_code, country, is_default) VALUES
(1,'Home','12 Market Street','Lagos','Lagos','100001','Nigeria',TRUE),
(2,'Office','24 Industrial Road','Abuja','FCT','900001','Nigeria',TRUE),
(3,'Home','45 King Road','Ibadan','Oyo','200001','Nigeria',TRUE),
(4,'Work','18 Tech Avenue','Kano','Kano','700001','Nigeria',FALSE),
(5,'Home','99 Unity Street','Port Harcourt','Rivers','500001','Nigeria',TRUE),
(6,'Office','20 Business Hub','Kaduna','Kaduna','800001','Nigeria',FALSE),
(7,'Home','77 Broad Street','Lagos','Lagos','100002','Nigeria',TRUE),
(8,'Work','14 Green Lane','Enugu','Enugu','400001','Nigeria',FALSE),
(9,'Home','5 Airport Road','Benin City','Edo','300001','Nigeria',TRUE),
(10,'Home','88 Water Street','Jos','Plateau','930001','Nigeria',TRUE)
ON DUPLICATE KEY UPDATE 
label=VALUES(label),
line1=VALUES(line1),
city=VALUES(city),
state=VALUES(state),
postal_code=VALUES(postal_code),
country=VALUES(country),
is_default=VALUES(is_default);

-- === Categories (5 categories) ===
INSERT INTO categories (name, slug) VALUES
('Electronics','electronics'),
('Fashion','fashion'),
('Books','books'),
('Home Appliances','home-appliances'),
('Sports','sports')
ON DUPLICATE KEY UPDATE 
name=VALUES(name);

-- === Products (10 products) ===
INSERT INTO products (sku, name, description, price) VALUES
('SKU-1001','Smartphone','Latest Android smartphone',250.00),
('SKU-1002','Laptop','15-inch laptop with 8GB RAM',750.00),
('SKU-2001','T-Shirt','Cotton T-shirt',20.00),
('SKU-2002','Jeans','Blue denim jeans',40.00),
('SKU-3001','Novel','Best-selling fiction novel',15.00),
('SKU-3002','Textbook','University-level textbook',55.00),
('SKU-4001','Microwave','800W microwave oven',120.00),
('SKU-4002','Blender','High-speed kitchen blender',65.00),
('SKU-5001','Football','Standard size 5 football',30.00),
('SKU-5002','Tennis Racket','Lightweight tennis racket',80.00)
ON DUPLICATE KEY UPDATE 
name=VALUES(name),
description=VALUES(description),
price=VALUES(price);

-- === Product-Category relationships ===
INSERT INTO product_categories (product_id, category_id)
VALUES 
(1, (SELECT category_id FROM categories WHERE slug='electronics')),
(2, (SELECT category_id FROM categories WHERE slug='electronics')),
(3, (SELECT category_id FROM categories WHERE slug='fashion')),
(4, (SELECT category_id FROM categories WHERE slug='fashion')),
(5, (SELECT category_id FROM categories WHERE slug='books')),
(6, (SELECT category_id FROM categories WHERE slug='books')),
(7, (SELECT category_id FROM categories WHERE slug='home-appliances')),
(8, (SELECT category_id FROM categories WHERE slug='home-appliances')),
(9, (SELECT category_id FROM categories WHERE slug='sports')),
(10, (SELECT category_id FROM categories WHERE slug='sports'))
ON DUPLICATE KEY UPDATE category_id = VALUES(category_id);

-- === Inventory (10 products) ===
INSERT INTO inventory (product_id, quantity, reorder_level) VALUES
(1,100,10),(2,50,5),(3,200,20),(4,150,15),(5,300,30),
(6,80,10),(7,60,5),(8,120,10),(9,400,40),(10,90,10)
ON DUPLICATE KEY UPDATE 
quantity=VALUES(quantity),
reorder_level=VALUES(reorder_level);

-- === Orders (5 orders) ===
INSERT INTO orders (user_id, order_status, total_amount, shipping_address_id, billing_address_id) VALUES
(1,'paid',270.00,1,1),
(2,'pending',750.00,2,2),
(3,'completed',55.00,3,3),
(4,'paid',185.00,4,4),
(5,'processing',120.00,5,5)
ON DUPLICATE KEY UPDATE 
order_status=VALUES(order_status),
total_amount=VALUES(total_amount),
shipping_address_id=VALUES(shipping_address_id),
billing_address_id=VALUES(billing_address_id);

-- === Order Items (10 items) ===
INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount) VALUES
(1,1,1,250.00,0.00),(1,3,1,20.00,0.00),
(2,2,1,750.00,0.00),
(3,6,1,55.00,0.00),
(4,4,2,40.00,0.00),(4,5,1,15.00,0.00),(4,9,1,30.00,0.00),
(5,7,1,120.00,0.00)
ON DUPLICATE KEY UPDATE 
quantity=VALUES(quantity),
unit_price=VALUES(unit_price),
discount=VALUES(discount);

-- === Payments (5 payments) ===
ALTER TABLE payments 
MODIFY COLUMN status ENUM('succeeded','failed','pending','initiated','processing') NOT NULL;
INSERT INTO payments (order_id, provider, provider_transaction_id, amount, status) VALUES
(1,'Paystack','TXN001',270.00,'succeeded'),
(2,'Flutterwave','TXN002',750.00,'initiated'),
(3,'Stripe','TXN003',55.00,'succeeded'),
(4,'PayPal','TXN004',185.00,'succeeded'),
(5,'Paystack','TXN005',120.00,'processing')
ON DUPLICATE KEY UPDATE 
provider=VALUES(provider),
provider_transaction_id=VALUES(provider_transaction_id),
amount=VALUES(amount),
status=VALUES(status);

-- === Reviews (10 reviews) ===
INSERT INTO reviews (product_id, user_id, rating, title, body) VALUES
(1,1,5,'Amazing phone','Fast, good battery life'),
(2,2,4,'Solid laptop','Good value for money'),
(3,3,3,'Decent T-shirt','Fabric is okay'),
(4,4,5,'Perfect Jeans','Great fit and style'),
(5,5,4,'Nice Novel','Kept me hooked'),
(6,6,5,'Helpful Textbook','Well explained concepts'),
(7,7,4,'Good Microwave','Cooks evenly'),
(8,8,3,'Average Blender','Gets the job done'),
(9,9,5,'Great Football','Durable and strong'),
(10,10,4,'Nice Racket','Good grip and lightweight')
ON DUPLICATE KEY UPDATE 
rating=VALUES(rating),
title=VALUES(title),
body=VALUES(body);

-- === Wishlist (10 entries) ===
INSERT INTO wishlists (user_id, product_id) VALUES
(1,2),(2,1),(3,5),(4,6),(5,7),(6,8),(7,3),(8,4),(9,9),(10,10)
ON DUPLICATE KEY UPDATE 
product_id=VALUES(product_id);

-- END OF SCRIPT