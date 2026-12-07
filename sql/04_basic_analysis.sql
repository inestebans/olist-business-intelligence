-- =====================================================
-- OLIST E-COMMERCE
-- Phase 4: SQL & Business Analysis
-- 04 - Basic Analysis
-- Database: olist_ecommerce
-- PostgreSQL 16
-- =====================================================


-- 1. Order distribution by status

SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders),
        2
    ) AS percentage
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- Results:
-- Total orders: 99441
-- Delivered: 96478 (97.02%)
-- Shipped: 1107 (1.11%)
-- Canceled: 625 (0.63%)
-- Unavailable: 609 (0.61%)
-- Invoiced: 314 (0.32%)
-- Processing: 301 (0.30%)
-- Created: 5 (0.01%)
-- Approved: 2 (0.00% after rounding).

-- Business insight:
-- Most orders are classified as delivered,
-- representing 97.02% of all registered orders.


-- 2. Monthly order evolution

SELECT
    DATE_TRUNC('month', order_purchase_timestamp)::DATE
        AS order_month,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_month
ORDER BY order_month ASC;

-- Results:
-- Total orders: 99441
-- Recorded months: 25
-- First recorded month: September 2016
-- Last recorded month: October 2018
-- Peak month: November 2017 (7544 orders).
-- No orders were recorded in November 2016.

-- Business insight:
-- Order volume shows an overall upward trend during 2017,
-- reaching its highest level in November 2017.
-- Commercial activity remains relatively stable
-- between January and August 2018.
-- The sharp decline in September and October 2018
-- may reflect incomplete data coverage rather than
-- an actual decline in business performance.


-- 3. Payment method distribution

SELECT
    payment_type,
    COUNT(*) AS total_records,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM order_payments), 2
    ) AS record_percentage,
    SUM(payment_value) AS total_payment_value,
    ROUND(
        SUM(payment_value) * 100.0 /
        (SELECT SUM(payment_value) FROM order_payments), 2
    ) AS value_percentage,
    ROUND(AVG(payment_value), 2) AS average_payment_value
FROM order_payments
GROUP BY payment_type
ORDER BY total_records DESC;

-- Results:
-- Credit card: 76795 records (73.92%).
-- Total credit card value: 12542084.19 BRL (78.34%).
-- Boleto: 19784 records (19.04%).
-- Voucher: 5775 records (5.56%).
-- Debit card: 1529 records (1.47%).
-- Undefined payment method: 3 records.
-- Results match the previous Excel analysis.

-- Business insight:
-- Credit cards are the dominant payment method,
-- both in transaction frequency and monetary value.
-- Credit cards also have the highest average payment
-- value per record (163.32 BRL).
-- Boleto is the second most frequently used method.


-- 4. Payment installment distribution

SELECT
    CASE
        WHEN payment_installments = 0 THEN 'Zero installments'
        WHEN payment_installments = 1 THEN 'Single installment'
        WHEN payment_installments > 1 THEN 'Multiple installments'
        ELSE 'Other'
    END AS installment_category,
    COUNT(*) AS total_records,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM order_payments), 2
    ) AS record_percentage,
    SUM(payment_value) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value
FROM order_payments
GROUP BY installment_category
ORDER BY total_records DESC;

-- Results:
-- Single installment: 52546 records (50.58%).
-- Total value: 5907233.36 BRL.
-- Average payment value: 112.42 BRL.
-- Multiple installments: 51338 records (49.42%).
-- Total value: 10101450.13 BRL.
-- Average payment value: 196.76 BRL.
-- Zero installments: 2 records.
-- Total value: 188.63 BRL.
-- Record distribution matches the Excel analysis.

-- Business insight:
-- Payment records are almost evenly distributed
-- between single and multiple installments.
-- However, multiple-installment payments have
-- an approximately 75% higher average value.
-- Higher payment values are associated with
-- the use of multiple installments.
-- This association does not establish causality.
-- Zero-installment records remain pending validation.


-- 5. Delivery performance analysis
-- 5.1. Delivery time analysis

SELECT
    COUNT(*) AS orders_with_delivery_date,
    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (
                order_delivered_customer_date -
                order_purchase_timestamp
            )) / 86400
        ), 2
    ) AS average_delivery_days,
    MIN(
        order_delivered_customer_date::DATE -
        order_purchase_timestamp::DATE
    ) AS minimum_calendar_days,
    MAX(
        order_delivered_customer_date::DATE -
        order_purchase_timestamp::DATE
    ) AS maximum_calendar_days
FROM orders
WHERE order_delivered_customer_date IS NOT NULL;

-- Results:
-- Orders with delivery date: 96476
-- Average delivery time: 12.56 days
-- Minimum calendar days: 0
-- Maximum calendar days: 210
-- Average delivery time matches the Excel analysis.
-- Orders without delivery date are excluded.

-- Business insight:
-- The average delivery time is approximately 13 days.
-- Some orders were delivered on the purchase date,
-- while others took up to 210 calendar days.
-- Extremely long delivery times require
-- further investigation.


-- 5.2. Delivery deadline performance

SELECT
    CASE
        WHEN order_delivered_customer_date::DATE <
             order_estimated_delivery_date::DATE
            THEN 'Early delivery'
        WHEN order_delivered_customer_date::DATE =
             order_estimated_delivery_date::DATE
            THEN 'On-time delivery'
        ELSE 'Late delivery'
    END AS delivery_status,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 /
        (
            SELECT COUNT(*)
            FROM orders
            WHERE order_delivered_customer_date IS NOT NULL
        ), 2
    ) AS percentage
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
GROUP BY delivery_status
ORDER BY total_orders DESC;

-- Results:
-- Early delivery: 88649 orders (91.89%).
-- On-time delivery: 1292 orders (1.34%).
-- Late delivery: 6535 orders (6.77%).
-- Total orders with delivery date: 96476.
-- Orders without delivery date excluded: 2965.
-- Results match the previous Excel analysis.

-- Business insight:
-- 93.23% of orders with a recorded delivery date
-- were received on or before the estimated date.
-- Overall delivery performance is favorable.
-- However, late deliveries represent an opportunity
-- for further logistics analysis and improvement.


-- 6. Order composition analysis

SELECT
    CASE
        WHEN total_items = 1 THEN 'Single-item order'
        ELSE 'Multiple-item order'
    END AS order_category,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(DISTINCT order_id) FROM order_items),
        2
    ) AS percentage
FROM (
    SELECT
        order_id,
        COUNT(*) AS total_items
    FROM order_items
    GROUP BY order_id
) AS order_composition
GROUP BY order_category
ORDER BY total_orders DESC;

-- Results:
-- Single-item orders: 88863 (90.06%).
-- Multiple-item orders: 9803 (9.94%).
-- Total orders with associated items: 98666.
-- Orders without associated items excluded: 775.
-- Order counts match the previous Excel analysis.
-- Minor percentage discrepancies identified in Excel.
-- SQL percentages confirmed as correct.

-- Business insight:
-- Single-item orders account for approximately
-- 90% of all orders with associated items.
-- Multiple-item orders represent a relatively
-- small proportion of the total.
-- Further analysis could explore opportunities
-- to increase the number of items per order.


-- =====================================================
-- BASIC ANALYSIS - FINAL CONCLUSIONS
-- =====================================================
-- 97.02% of registered orders are classified as delivered.
-- Order volume shows an overall upward trend during 2017.
-- November 2017 recorded the highest order volume.
-- Credit cards dominate payment frequency and value.
-- Multiple-installment payments have a higher
-- average value than single-installment payments.
-- Average delivery time is 12.56 days.
-- 93.23% of orders with a recorded delivery date
-- were received on or before the estimated date.
-- Single-item orders represent 90.06% of orders
-- with associated items.
-- Main Excel findings reproduced using PostgreSQL.
-- Minor percentage discrepancies identified.
-- The database is ready for advanced business analysis.
-- =====================================================