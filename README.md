# ShopMY E-Commerce Analysis — MySQL

An end-to-end data analytics project using MySQL. This project covers the full data analyst workflow — from loading raw, messy data to cleaning it systematically and producing real business insights.

---

##  Project Structure

```
shopmy-ecommerce-analysis/
│
├── data/
│   ├── customers.csv
│   ├── products.csv
│   ├── orders.csv
│   └── order_items.csv
│
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_data_cleaning.sql
│   └── 03_analysis_queries.sql
│
└── README.md
```

---

##  Database Schema

Four related tables representing a Malaysian e-commerce business:

| Table | Rows | Description |
|---|---|---|
| `customers` | 73 | Customer profiles across 8 Malaysian cities |
| `products` | 30 | Product catalogue across 6 categories |
| `orders` | 120 | Order transactions with status and payment info |
| `order_items` | 201 | Individual line items per order |

**Relationships:**
- `orders.customer_id` → `customers.customer_id`
- `order_items.order_id` → `orders.order_id`
- `order_items.product_id` → `products.product_id`

---

## Data Cleaning

The raw dataset contained **19 categories of data quality issues** across all four tables:

### customers
- 8 missing emails, 19 missing phone numbers, 3 missing signup dates
- 1 completely blank row
- 1 duplicate customer (same person, different ID)
- City column had 24 variants for only 8 cities (`"KL"`, `"kuala lumpur"`, `"KUALA LUMPUR"` all meaning the same place)
- Gender column had 5 variants for 2 values (`"Male"`, `"male"`, `"M"`, `"Female"`, `"F"`)

### products
- One price stored as `"RM79.0"` (text with currency symbol)
- One negative price: `-5.00`
- Category column had `"office"`, `"Office"`, `"OFFICE"` as three separate values

### orders
- Status had 9 variants for 4 actual values including one with a trailing space (`"COMPLETED "`)
- 4 orders with future dates (2025) in a 2023-2024 dataset
- 1 order with wrong date format: `"15/03/2024"` instead of `"2024-03-15"`
- 1 order with an impossible date: `"2024-13-01"` (month 13)
- 4 orders with missing `customer_id` (ghost orders)
- 14 orders with missing payment method

### order_items
- 4 rows with `quantity = 0`
- 28 rows with `discount_pct > 100%` (impossible)
- 1 extreme price outlier: `unit_price = 99,999` for a RM6.50 product
- 4 rows with negative `unit_price` carried over from dirty products table

---

## 📊 Business Insights

### 1 — Revenue Overview
- **Total Revenue:** RM130,445
- **Average Item Value:** RM716.73
- **Total Orders:** 120 across 73 customers

### 2 — Top Customers
| Customer | City | Total Spent |
|---|---|---|
| Wong Yusof | Kuching | RM11,286 |
| Ling Menon | Kota Kinabalu | RM8,223 |
| Ling Ibrahim | Kuching | RM7,682 |

> Top 2 customers alone account for **15% of total revenue** — high concentration risk.

### 3 — Revenue by Category
| Category | Revenue | Share |
|---|---|---|
| Furniture | RM107,001 | 82% |
| Electronics | RM11,109 | 8.5% |
| Health | RM4,322 | 3.3% |
| Others | RM8,012 | 6.2% |

> Furniture dominates. The **Standing Desk alone = 52% of all revenue**.

### 4 — Cancellation Rates by City
| City | Cancel Rate |
|---|---|
| Malacca | 37.5% |
| Ipoh | 31.6% |
| Shah Alam | 10.0% |
| Kuching | 25.0% |

> Kuching has the most orders (28), strong revenue, and moderate cancel rate — best performing city overall.

### 5 — Customer Segmentation
| Segment | Customers | Avg Spent |
|---|---|---|
| High Value (>=RM5,000) | 4 | RM8,421 |
| Mid Value (>=RM1,000) | 4 | RM2,090 |
| Low Value (>=RM100) | 20 | RM368 |
| Minimal (<RM100) | 7 | RM42 |

> **52% of customers never completed a single order** — major conversion opportunity.

---

## Tools Used
- MySQL 8.0
- MySQL Workbench

---

## Key Learnings
- Always audit for NULLs, duplicates, and inconsistent values before any analysis
- Fixing a value in one table does not automatically fix it in related tables
- Always backup tables before any UPDATE or DELETE
- A trailing space in a category value is invisible to the eye but treated as a different value by MySQL
- DOUBLE data type causes floating point noise in financial calculations — use DECIMAL in production

---

*Project completed as part of a structured MySQL learning journey following a beginner-to-portfolio curriculum.*

