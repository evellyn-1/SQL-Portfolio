-- ============================================================
-- Customers and Products Analysis Using SQL
-- Database: stores.db (SQLite)
-- ============================================================


-- ------------------------------------------------------------
-- 0. Database overview: table name, number of attributes, number of rows
-- ------------------------------------------------------------
SELECT 'customers' AS table_name,
       (SELECT COUNT(*) FROM pragma_table_info('customers')) AS number_of_attributes,
       COUNT(*) AS number_of_rows
  FROM customers
UNION ALL
SELECT 'employees',
       (SELECT COUNT(*) FROM pragma_table_info('employees')),
       COUNT(*)
  FROM employees
UNION ALL
SELECT 'offices',
       (SELECT COUNT(*) FROM pragma_table_info('offices')),
       COUNT(*)
  FROM offices
UNION ALL
SELECT 'orderdetails',
       (SELECT COUNT(*) FROM pragma_table_info('orderdetails')),
       COUNT(*)
  FROM orderdetails
UNION ALL
SELECT 'orders',
       (SELECT COUNT(*) FROM pragma_table_info('orders')),
       COUNT(*)
  FROM orders
UNION ALL
SELECT 'payments',
       (SELECT COUNT(*) FROM pragma_table_info('payments')),
       COUNT(*)
  FROM payments
UNION ALL
SELECT 'productlines',
       (SELECT COUNT(*) FROM pragma_table_info('productlines')),
       COUNT(*)
  FROM productlines
UNION ALL
SELECT 'products',
       (SELECT COUNT(*) FROM pragma_table_info('products')),
       COUNT(*)
  FROM products;


-- ============================================================
-- QUESTION 1: Which products should we order more of or less of?
-- ============================================================

-- 1.1 Low stock per product (correlated subquery, rounded DOWN to 2 decimals)
-- low stock = total quantity ordered / quantity in stock
-- Note: 100.0 forces floating-point division (SQLite divides INTEGER / INTEGER as integers)
SELECT p.productCode,
       CAST(100.0 * (SELECT SUM(od.quantityOrdered)
                       FROM orderdetails AS od
                      WHERE p.productCode = od.productCode)
            / p.quantityInStock AS INTEGER) / 100.0 AS low_stock
  FROM products AS p
 GROUP BY p.productCode
 ORDER BY low_stock DESC
 LIMIT 10;


-- 1.2 Product performance (sales revenue per product), top 10
SELECT productCode,
       SUM(quantityOrdered * priceEach) AS product_performance
  FROM orderdetails
 GROUP BY productCode
 ORDER BY product_performance DESC
 LIMIT 10;


-- 1.3 Priority products for restocking
-- Step 1: the 10 products closest to being out of stock (low_stock)
-- Step 2: the sales performance of only those products (IN operator)
-- Step 3: rank them by performance, best first
-- Note: ROUND(..., 2) is used here instead of rounding down. With rounding down,
--       "The Mayflower" (1.2185) and the "1996 Peterbilt ..." (1.2138) both end up at 1.21,
--       a tie for 10th place that LIMIT 10 would resolve arbitrarily.
WITH
low_stock AS (
SELECT p.productCode,
       ROUND(1.0 * (SELECT SUM(od.quantityOrdered)
                      FROM orderdetails AS od
                     WHERE p.productCode = od.productCode)
             / p.quantityInStock, 2) AS low_stock
  FROM products AS p
 GROUP BY p.productCode
 ORDER BY low_stock DESC
 LIMIT 10
),
product_performance AS (
SELECT productCode,
       SUM(quantityOrdered * priceEach) AS product_performance
  FROM orderdetails
 WHERE productCode IN (SELECT productCode FROM low_stock)
 GROUP BY productCode
)
SELECT pr.productName,
       pr.productLine
  FROM products AS pr
  JOIN product_performance AS pp
    ON pr.productCode = pp.productCode
 ORDER BY pp.product_performance DESC;


-- ============================================================
-- QUESTION 2: How should we match marketing and communication strategies
--             to customer behavior?
-- ============================================================

-- 2.1 Profit per customer
SELECT o.customerNumber,
       SUM(od.quantityOrdered * (od.priceEach - p.buyPrice)) AS profit
  FROM orders AS o
  JOIN orderdetails AS od
    ON o.orderNumber = od.orderNumber
  JOIN products AS p
    ON p.productCode = od.productCode
 GROUP BY o.customerNumber;


-- 2.2 Top five VIP customers
WITH
profit AS (
SELECT o.customerNumber,
       SUM(od.quantityOrdered * (od.priceEach - p.buyPrice)) AS profit
  FROM orders AS o
  JOIN orderdetails AS od
    ON o.orderNumber = od.orderNumber
  JOIN products AS p
    ON p.productCode = od.productCode
 GROUP BY o.customerNumber
)
SELECT c.contactLastName,
       c.contactFirstName,
       c.city,
       c.country,
       profit.profit
  FROM customers AS c
  JOIN profit
    ON c.customerNumber = profit.customerNumber
 ORDER BY profit.profit DESC
 LIMIT 5;


-- 2.3 Top five least-engaged customers
-- Note: customers without any order do not appear here (inner join).
WITH
profit AS (
SELECT o.customerNumber,
       SUM(od.quantityOrdered * (od.priceEach - p.buyPrice)) AS profit
  FROM orders AS o
  JOIN orderdetails AS od
    ON o.orderNumber = od.orderNumber
  JOIN products AS p
    ON p.productCode = od.productCode
 GROUP BY o.customerNumber
)
SELECT c.contactLastName,
       c.contactFirstName,
       c.city,
       c.country,
       profit.profit
  FROM customers AS c
  JOIN profit
    ON c.customerNumber = profit.customerNumber
 ORDER BY profit.profit ASC
 LIMIT 5;


-- ============================================================
-- QUESTION 3: How much can we spend on acquiring new customers?
-- ============================================================

-- 3.1 Customer Lifetime Value (LTV) = average profit per customer
WITH
profit AS (
SELECT o.customerNumber,
       SUM(od.quantityOrdered * (od.priceEach - p.buyPrice)) AS profit
  FROM orders AS o
  JOIN orderdetails AS od
    ON o.orderNumber = od.orderNumber
  JOIN products AS p
    ON p.productCode = od.productCode
 GROUP BY o.customerNumber
)
SELECT AVG(profit) AS avg_profit
  FROM profit;
