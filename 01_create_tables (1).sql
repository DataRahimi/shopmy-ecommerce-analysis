-- ============================================================
-- ShopMY E-Commerce Analysis
-- File 1: Create Tables
-- Description: Creates the shopmy_db database and all 4 tables
-- Run this file first before loading any data
-- ============================================================

CREATE DATABASE IF NOT EXISTS shopmy_db;
USE shopmy_db;

-- ------------------------------------------------------------
-- Table 1: customers
-- Stores customer profile information
-- Primary key: customer_id
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS customers (
    customer_id   INT,
    first_name    TEXT,
    last_name     TEXT,
    email         TEXT,
    phone         TEXT,
    city          TEXT,
    gender        TEXT,
    signup_date   TEXT
);

-- ------------------------------------------------------------
-- Table 2: products
-- Stores the product catalogue across 6 categories
-- Primary key: product_id
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS products (
    product_id    INT,
    product_name  TEXT,
    category      TEXT,
    price         DOUBLE,
    description   TEXT
);

-- ------------------------------------------------------------
-- Table 3: orders
-- Stores order transactions
-- Foreign key: customer_id references customers
-- NOTE: order_date stored as TEXT due to dirty date formats in raw data
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS orders (
    order_id        INT,
    customer_id     TEXT,
    order_date      TEXT,
    shipping_date   TEXT,
    status          TEXT,
    payment_method  TEXT
);

-- ------------------------------------------------------------
-- Table 4: order_items
-- Stores individual line items per order
-- Foreign key: order_id references orders
-- Foreign key: product_id references products
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS order_items (
    item_id       INT,
    order_id      INT,
    product_id    INT,
    quantity      INT,
    unit_price    DOUBLE,
    discount_pct  DOUBLE
);
