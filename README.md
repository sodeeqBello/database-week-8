# 🛒 E-Commerce Database (MySQL)

## 📌 Overview

This project contains the SQL schema and seed data for a **fully functional e-commerce relational database**, designed using **MySQL**.
It models the essential components of an online store, including **users, products, categories, orders, payments, reviews, and relationships** between them.

The project is meant for:

* Students learning **SQL & Database Design**
* Developers looking for a **ready-to-use MySQL schema**
* Beginners practicing **MySQL Workbench**

---

## ⚙️ Features

* **Users Table** → Stores customer information
* **Products Table** → Stores product catalog with prices and stock
* **Categories Table** → Organizes products by categories
* **Product-Categories Table** → Many-to-many relationship between products and categories
* **Orders Table** → Handles customer orders
* **Order Items Table** → Tracks products inside each order
* **Payments Table** → Records payment transactions (Paystack, Flutterwave, Stripe, PayPal, etc.)
* **Reviews Table** → Allows users to leave reviews for products

---

## 🛠️ Tech Stack

* **Database:** MySQL (InnoDB Engine)
* **Tools:** MySQL Workbench / CLI

---

## 📂 Database Schema

Here’s a high-level schema diagram of the database:

```
Users (user_id) ─┐
                 ├── Orders (order_id) ─── Order_Items (order_item_id)
Products (product_id) ─┐       │
                       │       └── Payments (payment_id)
Categories (category_id) ─┐
                          └── Product_Categories (product_id, category_id)

Reviews (review_id) ──> Products & Users
```

---

## 🚀 Setup Instructions

###  Clone Repository

```bash
git clone https://github.com/your-username/ecommerce-db.git
cd ecommerce-db
```

---

## 📊 Example Queries

### 1. Get all products with their categories

```sql
SELECT p.name AS product, c.name AS category
FROM products p
JOIN product_categories pc ON p.product_id = pc.product_id
JOIN categories c ON pc.category_id = c.category_id;
```

### 2. Get orders with customer details

```sql
SELECT o.order_id, u.name AS customer, o.status, o.total_amount
FROM orders o
JOIN users u ON o.user_id = u.user_id;
```

### 3. Get product reviews with ratings

```sql
SELECT p.name AS product, r.rating, r.title, r.body
FROM reviews r
JOIN products p ON r.product_id = p.product_id;
```

---

## 🧩 Sample Data

* **Users:** 5 demo users
* **Products:** 10 products across multiple categories
* **Categories:** Electronics, Fashion, Books, Home Appliances, Sports
* **Payments:** Multiple providers (`Paystack`, `Flutterwave`, `Stripe`, `PayPal`)
* **Reviews:** Customers can rate products (1–5 stars)

---

## 🔑 Notes & Common Issues

* `reviews.user_id` uses `ON DELETE SET NULL`, so it must allow `NULL` values.
* To prevent **duplicate entries** in junction tables (`product_categories`, `order_items`), use **primary keys on both IDs** and `ON DUPLICATE KEY UPDATE`.
* `payments.status` is restricted by ENUM. Update with:

```sql
ALTER TABLE payments 
MODIFY COLUMN status ENUM('initiated', 'processing', 'succeeded', 'failed', 'refunded') NOT NULL;
```

---

## 📌 Future Improvements

* Add **shipping & delivery table**
* Add **discounts/coupons system**
* Add **user authentication table (roles, permissions)**
* Add **admin dashboards/reporting queries**

---

## 📜 License

This project is open-source under the **MIT License**. Please feel free to use and modify it for personal or educational reasons.

---
