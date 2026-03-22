-- ============================================================
-- ShopMY E-Commerce Analysis
-- File 3: Analysis Queries
-- Description: 5 business questions answered with SQL
-- Run AFTER data cleaning (02_data_cleaning.sql)
-- ============================================================

USE shopmy_db;

-- ============================================================
-- EXPLORATION — Revenue Overview
-- Question: What is the overall revenue picture?
-- Finding: Gross revenue RM130,445 but heavily skewed by
--          furniture orders. Min value = 0 (free product, valid).
-- ============================================================
SELECT
    COUNT(*)                                    AS total_items,
    ROUND(SUM(unit_price * quantity), 2)        AS gross_revenue,
    ROUND(AVG(unit_price * quantity), 2)        AS avg_item_value,
    ROUND(MIN(unit_price * quantity), 2)        AS min_item_value,
    ROUND(MAX(unit_price * quantity), 2)        AS max_item_value
FROM order_items
WHERE quantity IS NOT NULL;


-- ============================================================
-- EXPLORATION — Orders by Status
-- Question: What percentage of orders actually complete?
-- Finding: Only 43.3% complete. 56.7% cancelled, pending,
--          or refunded — major revenue leakage.
-- ============================================================
SELECT
    status,
    COUNT(*)                                            AS order_count,
    ROUND(COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM orders), 1)               AS pct_of_total
FROM orders
GROUP BY status
ORDER BY order_count DESC;


-- ============================================================
-- QUESTION 1 — Who are the top 10 customers by spending?
-- Finding: Top 2 customers = 15% of total revenue.
--          Kuching appears 3 times in top 10 despite being
--          a smaller city — worth investigating further.
-- ============================================================
SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name)          AS customer_name,
    c.city,
    COUNT(DISTINCT o.order_id)                       AS total_orders,
    ROUND(SUM(oi.unit_price * oi.quantity), 2)       AS total_spent
FROM customers c
JOIN orders o      ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id   = oi.order_id
WHERE o.status = 'completed'
  AND oi.quantity IS NOT NULL
GROUP BY c.customer_id, c.first_name, c.last_name, c.city
ORDER BY total_spent DESC
LIMIT 10;


-- ============================================================
-- QUESTION 2 — What is the monthly revenue trend?
-- Finding: Revenue is very spiky with no consistent growth.
--          2024-03 is the best month (RM12,145).
--          2023-07 is the worst (RM18.37).
--          2023-09 has zero completed orders entirely.
-- ============================================================
SELECT
    DATE_FORMAT(o.order_date, '%Y-%m')              AS month,
    COUNT(DISTINCT o.order_id)                      AS orders,
    ROUND(SUM(oi.unit_price * oi.quantity), 2)      AS monthly_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status = 'completed'
  AND o.order_date IS NOT NULL
  AND oi.quantity IS NOT NULL
GROUP BY month
ORDER BY month ASC;


-- ============================================================
-- QUESTION 3 — What is the cancellation rate by city?
-- Finding: Malacca (37.5%) and Ipoh (31.6%) have dangerously
--          high cancel rates. Shah Alam (10%) is the healthiest.
--          Kuching has the most orders AND best revenue — top city.
-- ============================================================
SELECT
    c.city,
    COUNT(DISTINCT o.order_id)                          AS total_orders,
    SUM(CASE WHEN o.status = 'cancelled'
             THEN 1 ELSE 0 END)                         AS cancelled,
    ROUND(SUM(CASE WHEN o.status = 'cancelled'
             THEN 1 ELSE 0 END) * 100.0 /
             COUNT(DISTINCT o.order_id), 1)             AS cancel_rate_pct
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.city
ORDER BY cancel_rate_pct DESC;


-- ============================================================
-- QUESTION 4 — What are the best selling products?
-- Finding: Furniture dominates completely.
--          Standing Desk alone = 52% of gross revenue.
--          Top 4 products are ALL furniture.
--          Posture Corrector is the volume leader in Health.
-- ============================================================
SELECT
    p.product_name,
    p.category,
    p.price,
    COUNT(oi.item_id)                               AS times_ordered,
    SUM(oi.quantity)                                AS total_qty_sold,
    ROUND(SUM(oi.unit_price * oi.quantity), 2)      AS total_revenue
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
WHERE oi.quantity IS NOT NULL
GROUP BY p.product_id, p.product_name, p.category, p.price
ORDER BY total_revenue DESC
LIMIT 10;


-- ============================================================
-- QUESTION 5 — Customer segmentation by spending tier
-- Finding: Only 35 of 73 customers ever completed an order.
--          52% of the customer base has NEVER converted.
--          4 High Value customers carry the entire business.
--          20 Low Value customers = upsell opportunity.
-- ============================================================
SELECT
    CASE
        WHEN total_spent >= 5000 THEN 'High Value'
        WHEN total_spent >= 1000 THEN 'Mid Value'
        WHEN total_spent >= 100  THEN 'Low Value'
        ELSE 'Minimal'
    END                                             AS segment,
    COUNT(*)                                        AS customer_count,
    ROUND(AVG(total_spent), 2)                      AS avg_spent
FROM (
    SELECT
        c.customer_id,
        ROUND(SUM(oi.unit_price * oi.quantity), 2)  AS total_spent
    FROM customers c
    JOIN orders o       ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id    = oi.order_id
    WHERE o.status = 'completed'
      AND oi.quantity IS NOT NULL
    GROUP BY c.customer_id
) AS customer_totals
GROUP BY segment
ORDER BY avg_spent DESC;


-- ============================================================
-- BONUS — Revenue by category
-- Finding: Furniture = 82% of all revenue from same item
--          count as Electronics. High dependency on one category.
-- ============================================================
SELECT
    p.category,
    COUNT(oi.item_id)                               AS items_sold,
    ROUND(SUM(oi.unit_price * oi.quantity), 2)      AS total_revenue,
    ROUND(SUM(oi.unit_price * oi.quantity) * 100.0 /
        SUM(SUM(oi.unit_price * oi.quantity)) OVER(), 1) AS pct_of_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
WHERE oi.quantity IS NOT NULL
GROUP BY p.category
ORDER BY total_revenue DESC;


-- ============================================================
-- PORTFOLIO VIEW — Customer summary (reusable, shareable)
-- Creates a clean summary view combining all 3 tables
-- ============================================================
CREATE OR REPLACE VIEW customer_summary AS
SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name)          AS customer_name,
    c.city,
    c.signup_date,
    COUNT(DISTINCT o.order_id)                       AS total_orders,
    SUM(CASE WHEN o.status = 'completed'
             THEN 1 ELSE 0 END)                      AS completed_orders,
    COALESCE(ROUND(SUM(
        CASE WHEN o.status = 'completed'
             THEN oi.unit_price * oi.quantity
             ELSE 0 END), 2), 0)                     AS total_spent,
    COALESCE(ROUND(AVG(
        CASE WHEN o.status = 'completed'
             THEN oi.unit_price * oi.quantity
             END), 2), 0)                            AS avg_order_value,
    MIN(o.order_date)                                AS first_order,
    MAX(o.order_date)                                AS last_order
FROM customers c
LEFT JOIN orders o       ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON o.order_id    = oi.order_id
                         AND oi.quantity IS NOT NULL
GROUP BY c.customer_id, c.first_name, c.last_name, c.city, c.signup_date;

-- Query the view
SELECT * FROM customer_summary
ORDER BY total_spent DESC;
