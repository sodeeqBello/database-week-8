--a) Join users, orders, and order_items to get a list of users with their orders and the items in those orders.
USE ecommerce_db;
SELECT 
    u.first_name,
    u.last_name,
    o.order_id,
    o.order_status,
    oi.quantity,
    p.name AS product_name,
    oi.unit_price
FROM users u
JOIN orders o ON u.user_id = o.user_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id;

--b) View order summary (already created as vw_order_summary)
SELECT * FROM vw_order_summary;

--c) Products with their categories
SELECT 
    p.name AS product,
    c.name AS category
FROM products p
JOIN product_categories pc ON p.product_id = pc.product_id
JOIN categories c ON pc.category_id = c.category_id;

--d) Reviews with product and user
SELECT 
    r.review_id,
    p.name AS product,
    u.first_name,
    r.rating,
    r.title
FROM reviews r
JOIN products p ON r.product_id = p.product_id
JOIN users u ON r.user_id = u.user_id;

