-- =====================================================
-- OLIST E-COMMERCE
-- Phase 4: SQL & Business Analysis
-- 02 - Data Validation
-- Database: olist_ecommerce
-- PostgreSQL 16
-- =====================================================


-- 1. Record count validation

SELECT 'orders' AS table_name, COUNT(*) AS total_records
FROM orders

UNION ALL

SELECT 'order_payments', COUNT(*)
FROM order_payments

UNION ALL

SELECT 'order_items', COUNT(*)
FROM order_items;

-- Results:
-- Orders: 99441
-- Order payments: 103886
-- Order items: 112650
-- All record counts match the previous Excel analysis.


-- 2. NULL values validation - Orders

SELECT
    COUNT(*) - COUNT(order_id) AS null_order_id,
    COUNT(*) - COUNT(customer_id) AS null_customer_id,
    COUNT(*) - COUNT(order_status) AS null_order_status,
    COUNT(*) - COUNT(order_purchase_timestamp) AS null_purchase,
    COUNT(*) - COUNT(order_approved_at) AS null_approved,
    COUNT(*) - COUNT(order_delivered_carrier_date) AS null_carrier,
    COUNT(*) - COUNT(order_delivered_customer_date) AS null_delivery,
    COUNT(*) - COUNT(order_estimated_delivery_date) AS null_estimated
FROM orders;

-- Results:
-- Missing approval dates: 160
-- Missing carrier delivery dates: 1783
-- Missing customer delivery dates: 2965
-- No NULL values in the remaining columns.
-- Missing dates require further validation against order status.


-- 3. NULL values validation - Order Payments

SELECT
    COUNT(*) - COUNT(order_id) AS null_order_id,
    COUNT(*) - COUNT(payment_sequential) AS null_sequential,
    COUNT(*) - COUNT(payment_type) AS null_payment_type,
    COUNT(*) - COUNT(payment_installments) AS null_installments,
    COUNT(*) - COUNT(payment_value) AS null_payment_value
FROM order_payments;

-- Results:
-- No NULL values detected in any column.
-- All 103886 payment records are complete
-- regarding NULL values.
-- Results match the previous Excel analysis.


-- 4. NULL values validation - Order Items

SELECT
    COUNT(*) - COUNT(order_id) AS null_order_id,
    COUNT(*) - COUNT(order_item_id) AS null_item_id,
    COUNT(*) - COUNT(product_id) AS null_product_id,
    COUNT(*) - COUNT(seller_id) AS null_seller_id,
    COUNT(*) - COUNT(shipping_limit_date) AS null_shipping_date,
    COUNT(*) - COUNT(price) AS null_price,
    COUNT(*) - COUNT(freight_value) AS null_freight
FROM order_items;

-- Results:
-- No NULL values detected in any column.
-- All 112650 order item records are complete
-- regarding NULL values.


-- 5. Duplicate primary key validation

SELECT 'orders' AS table_name,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicates
FROM orders

UNION ALL

SELECT 'order_payments',
    COUNT(*) - COUNT(DISTINCT (order_id, payment_sequential))
FROM order_payments

UNION ALL

SELECT 'order_items',
    COUNT(*) - COUNT(DISTINCT (order_id, order_item_id))
FROM order_items;

-- Results:
-- Orders: 0 duplicate primary keys.
-- Order payments: 0 duplicate composite primary keys.
-- Order items: 0 duplicate composite primary keys.
-- Primary key uniqueness confirmed in all three tables.


-- 6. Unique order count validation

SELECT 'orders' AS table_name,
    COUNT(DISTINCT order_id) AS unique_orders
FROM orders

UNION ALL

SELECT 'order_payments',
    COUNT(DISTINCT order_id)
FROM order_payments

UNION ALL

SELECT 'order_items',
    COUNT(DISTINCT order_id)
FROM order_items;

-- Results:
-- Orders: 99441 unique orders.
-- Order payments: 99440 unique orders.
-- Order items: 98666 unique orders.
-- All results match the previous Excel analysis.
-- Orders may contain multiple payments and items.


-- 7. Economic values validation

SELECT
    SUM(price) AS total_price,
    ROUND(AVG(price), 2) AS average_price,
    SUM(freight_value) AS total_freight,
    ROUND(AVG(freight_value), 2) AS average_freight,
    ROUND(
        SUM(freight_value) / SUM(price) * 100, 2
    ) AS freight_percentage
FROM order_items;

-- Results:
-- Total price: 13591643.70 BRL
-- Average price: 120.65 BRL
-- Total freight: 2251909.54 BRL
-- Average freight: 19.99 BRL
-- Freight percentage: 16.57%
-- All results match the previous Excel analysis.
-- No decimal correction is required.


-- 7.1. Payment values validation

SELECT
    SUM(payment_value) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value,
    COUNT(DISTINCT order_id) AS unique_orders,
    ROUND(
        SUM(payment_value) / COUNT(DISTINCT order_id), 2
    ) AS average_payment_per_order
FROM order_payments;

-- Results:
-- Total payment value: 16008872.12 BRL
-- Average payment value: 154.10 BRL
-- Unique orders with payments: 99440
-- Average payment per order: 160.99 BRL
-- Average payment per order matches the Excel analysis.
-- No decimal correction is required.

-- 8. Data anomalies and inconsistencies
-- 8.1. Order status and delivery date inconsistencies


SELECT
    'Delivered orders without delivery date' AS anomaly,
    COUNT(*) AS total_records
FROM orders
WHERE order_status = 'delivered'
    AND order_delivered_customer_date IS NULL

UNION ALL

SELECT
    'Canceled orders with delivery date',
    COUNT(*)
FROM orders
WHERE order_status = 'canceled'
    AND order_delivered_customer_date IS NOT NULL;

-- Results:
-- Delivered orders without delivery date: 8
-- Canceled orders with delivery date: 6
-- Results match the previous Excel analysis.
-- Anomalous records are preserved without modification.
-- Further validation is required.


-- 8.2. Payment anomalies

SELECT
    'Payments with zero installments' AS anomaly,
    COUNT(*) AS total_records,
    SUM(payment_value) AS total_value
FROM order_payments
WHERE payment_installments = 0

UNION ALL

SELECT
    'Undefined payment method',
    COUNT(*),
    SUM(payment_value)
FROM order_payments
WHERE payment_type = 'not_defined';

-- Results:
-- Payments with zero installments: 2 records.
-- Total value: 188.63 BRL.
-- Undefined payment method: 3 records.
-- Total value: 0.00 BRL.
-- Results match the previous Excel analysis.
-- Anomalous records are preserved without modification.
-- Further validation is required.


-- 9. Referential integrity validation
-- 9.1. Orphan records validation

SELECT
    'Payments without matching order' AS validation,
    COUNT(*) AS orphan_records
FROM order_payments p
LEFT JOIN orders o
    ON p.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT
    'Items without matching order',
    COUNT(*)
FROM order_items i
LEFT JOIN orders o
    ON i.order_id = o.order_id
WHERE o.order_id IS NULL;

-- Results:
-- Payments without matching order: 0
-- Items without matching order: 0
-- No orphan records detected.
-- Referential integrity confirmed.
-- Foreign key constraints can be established.


-- =====================================================
-- DATA VALIDATION - FINAL CONCLUSIONS
-- =====================================================
-- All record counts match the previous Excel analysis.
-- No duplicate primary keys were detected.
-- NULL values are concentrated in order date columns.
-- Economic values were imported correctly.
-- No decimal correction is required.
-- Previously identified anomalies were confirmed.
-- Anomalous records are preserved without modification.
-- No orphan records were detected.
-- The dataset is ready for relational modeling
-- and further business analysis.
-- =====================================================