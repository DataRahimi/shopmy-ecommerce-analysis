-- ============================================================
-- ShopMY E-Commerce Analysis
-- File 2: Data Cleaning
-- Description: Full data audit and cleaning across all 4 tables
-- Run AFTER loading CSV data into all tables
-- ============================================================

USE shopmy_db;

-- ============================================================
-- STEP 0 — BACKUP ALL TABLES BEFORE CLEANING
-- Always back up before any UPDATE or DELETE
-- ============================================================
CREATE TABLE customers_backup   AS SELECT * FROM customers;
CREATE TABLE products_backup    AS SELECT * FROM products;
CREATE TABLE orders_backup      AS SELECT * FROM orders;
CREATE TABLE order_items_backup AS SELECT * FROM order_items;


-- ============================================================
-- STEP 1 — AUDIT (Run these to understand the problems first)
-- ============================================================

-- Row counts
SELECT COUNT(*) AS customers_rows   FROM customers;
SELECT COUNT(*) AS products_rows    FROM products;
SELECT COUNT(*) AS orders_rows      FROM orders;
SELECT COUNT(*) AS order_items_rows FROM order_items;

-- NULL audit — customers
SELECT
    COUNT(*)                                    AS total_rows,
    COUNT(*) - COUNT(NULLIF(email,''))          AS missing_email,
    COUNT(*) - COUNT(NULLIF(phone,''))          AS missing_phone,
    COUNT(*) - COUNT(NULLIF(signup_date,''))    AS missing_signup_date,
    COUNT(*) - COUNT(NULLIF(city,''))           AS missing_city
FROM customers;

-- NULL audit — orders
SELECT
    COUNT(*)                                        AS total_rows,
    COUNT(*) - COUNT(NULLIF(customer_id,''))        AS missing_customer_id,
    COUNT(*) - COUNT(NULLIF(shipping_date,''))      AS missing_shipping_date,
    COUNT(*) - COUNT(NULLIF(payment_method,''))     AS missing_payment
FROM orders;

-- City variants
SELECT city, COUNT(*) AS count
FROM customers
GROUP BY city
ORDER BY count DESC;

-- Gender variants
SELECT gender, COUNT(*) AS count
FROM customers
GROUP BY gender
ORDER BY count DESC;

-- Status variants
SELECT status, COUNT(*) AS count
FROM orders
GROUP BY status
ORDER BY count DESC;

-- Payment method variants
SELECT payment_method, COUNT(*) AS count
FROM orders
GROUP BY payment_method
ORDER BY count DESC;

-- Category variants
SELECT category, COUNT(*) AS count
FROM products
GROUP BY category;

-- Dirty prices
SELECT * FROM products WHERE CAST(price AS CHAR) LIKE 'RM%';
SELECT * FROM products WHERE price < 0;

-- Problem dates
SELECT order_id, order_date, shipping_date
FROM orders
WHERE order_date > '2024-12-31'
   OR order_date LIKE '%/%'
   OR LENGTH(order_date) <> 10;

-- order_items problems
SELECT COUNT(*) AS zero_or_negative_qty  FROM order_items WHERE quantity <= 0;
SELECT COUNT(*) AS impossible_discount   FROM order_items WHERE discount_pct > 100;
SELECT item_id, order_id, product_id, unit_price
FROM order_items ORDER BY unit_price DESC LIMIT 5;


-- ============================================================
-- STEP 2 — CLEAN: customers
-- ============================================================

-- 2a. Delete blank row
DELETE FROM customers
WHERE customer_id IS NULL OR customer_id = '';

-- 2b. Standardise gender
UPDATE customers
SET gender = CASE
    WHEN UPPER(TRIM(gender)) IN ('M', 'MALE')   THEN 'Male'
    WHEN UPPER(TRIM(gender)) IN ('F', 'FEMALE') THEN 'Female'
    ELSE NULL
END;

-- 2c. Standardise city names
UPDATE customers SET city = 'Kuala Lumpur'  WHERE UPPER(TRIM(city)) IN ('KL','KUALA LUMPUR');
UPDATE customers SET city = 'Penang'        WHERE UPPER(TRIM(city)) = 'PENANG';
UPDATE customers SET city = 'Johor Bahru'   WHERE UPPER(TRIM(city)) IN ('JB','JOHOR BAHRU');
UPDATE customers SET city = 'Ipoh'          WHERE UPPER(TRIM(city)) = 'IPOH';
UPDATE customers SET city = 'Kota Kinabalu' WHERE UPPER(TRIM(city)) IN ('KK','KOTA KINABALU');
UPDATE customers SET city = 'Malacca'       WHERE UPPER(TRIM(city)) IN ('MALACCA','MELAKA');
UPDATE customers SET city = 'Kuching'       WHERE UPPER(TRIM(city)) = 'KUCHING';
UPDATE customers SET city = 'Shah Alam'     WHERE UPPER(TRIM(city)) IN ('SHAH ALAM','SHAH ALAM');

-- 2d. Remove duplicate customer (customer_id 74 is a duplicate of customer_id 5)
DELETE FROM customers WHERE customer_id = 74;

-- Verify customers
SELECT COUNT(*) AS total_rows FROM customers;             -- expect 73
SELECT DISTINCT city FROM customers ORDER BY city;        -- expect 8 clean cities
SELECT gender, COUNT(*) FROM customers GROUP BY gender;   -- expect Male/Female/NULL only


-- ============================================================
-- STEP 3 — CLEAN: products
-- ============================================================

-- 3a. Standardise category case
UPDATE products SET category = 'Office'
WHERE UPPER(TRIM(category)) = 'OFFICE';

-- 3b. Strip RM prefix from price
UPDATE products
SET price = REPLACE(price, 'RM', '')
WHERE CAST(price AS CHAR) LIKE 'RM%';

-- 3c. Fix negative price (Screen Cleaner)
UPDATE products SET price = 5.00 WHERE price < 0;

-- 3d. Restore missing product 22 if needed
INSERT IGNORE INTO products (product_id, product_name, category, price, description)
VALUES (22, 'Snack Box Monthly', 'Kitchen', 79.00, 'Monthly subscription');

-- Verify products
SELECT COUNT(*) AS total_rows FROM products;              -- expect 30
SELECT DISTINCT category FROM products ORDER BY category; -- expect 6 clean categories
SELECT * FROM products WHERE price <= 0;                  -- expect 1 row (Stress Ball, price=0)


-- ============================================================
-- STEP 4 — CLEAN: orders
-- ============================================================

-- 4a. Trim and lowercase status
UPDATE orders SET status = LOWER(TRIM(status));

-- 4b. Standardise payment methods
UPDATE orders SET payment_method = 'Credit Card'
WHERE LOWER(TRIM(payment_method)) = 'credit card';

UPDATE orders SET payment_method = 'Online Banking'
WHERE LOWER(TRIM(payment_method)) = 'online banking';

UPDATE orders SET payment_method = 'E-Wallet'
WHERE LOWER(TRIM(payment_method)) IN ('e-wallet', 'ewallet');

UPDATE orders SET payment_method = 'Cash on Delivery'
WHERE LOWER(TRIM(payment_method)) IN ('cod', 'cash on delivery');

-- 4c. Fix wrong date format (15/03/2024 -> 2024-03-15)
UPDATE orders
SET order_date = '2024-03-15'
WHERE order_id = 1081;

-- 4d. NULL out impossible and future dates
UPDATE orders SET order_date = NULL WHERE order_date = '2024-13-01';
UPDATE orders SET order_date = NULL, shipping_date = NULL
WHERE order_date > '2024-12-31';

-- Verify orders
SELECT status, COUNT(*) FROM orders GROUP BY status;              -- expect 4 clean values
SELECT payment_method, COUNT(*) FROM orders GROUP BY payment_method;
SELECT COUNT(*) FROM orders WHERE order_date > '2024-12-31';      -- expect 0


-- ============================================================
-- STEP 5 — CLEAN: order_items
-- ============================================================

-- 5a. NULL out zero or negative quantities
UPDATE order_items SET quantity = NULL WHERE quantity <= 0;

-- 5b. NULL out impossible discounts
UPDATE order_items SET discount_pct = NULL WHERE discount_pct > 100;

-- 5c. Fix extreme price outlier (Sticky Notes at 99999)
UPDATE order_items SET unit_price = 6.50 WHERE item_id = 6;

-- 5d. Fix negative unit prices carried from dirty products (Screen Cleaner)
UPDATE order_items SET unit_price = 5.00
WHERE product_id = 29 AND unit_price = -5;

-- Verify order_items
SELECT COUNT(*) AS zero_qty      FROM order_items WHERE quantity <= 0;       -- expect 0
SELECT COUNT(*) AS bad_discount  FROM order_items WHERE discount_pct > 100;  -- expect 0
SELECT COUNT(*) AS negative_line FROM order_items WHERE unit_price * quantity < 0; -- expect 0


-- ============================================================
-- STEP 6 — FINAL VERIFICATION
-- ============================================================
SELECT 'customers'   AS tbl, COUNT(*) AS rows FROM customers
UNION ALL
SELECT 'products',   COUNT(*) FROM products
UNION ALL
SELECT 'orders',     COUNT(*) FROM orders
UNION ALL
SELECT 'order_items',COUNT(*) FROM order_items;
