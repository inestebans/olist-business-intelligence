-- =====================================================
-- OLIST E-COMMERCE
-- Phase 4: SQL & Business Analysis
-- 06 - Business Analysis
-- Database: olist_ecommerce
-- PostgreSQL 16
-- =====================================================


-- 1. Executive Business Overview

WITH order_kpis AS (
    SELECT
        COUNT(*) AS total_orders,
        COUNT(*) FILTER (
            WHERE order_status = 'delivered'
        ) AS delivered_orders,
        COUNT(*) FILTER (
            WHERE order_status = 'canceled'
        ) AS canceled_orders
    FROM orders
),

payment_kpis AS (
    SELECT
        SUM(payment_value) AS total_payment_value,
        ROUND(
            SUM(payment_value) /
            COUNT(DISTINCT order_id), 2
        ) AS average_payment_per_order
    FROM order_payments
),

item_kpis AS (
    SELECT
        SUM(price) AS total_item_value,
        SUM(freight_value) AS total_freight,
        COUNT(*) AS total_items
    FROM order_items
),

logistics_kpis AS (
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
        COUNT(*) FILTER (
            WHERE order_delivered_customer_date::DATE >
                  order_estimated_delivery_date::DATE
        ) AS late_orders
    FROM orders
    WHERE order_delivered_customer_date IS NOT NULL
)

SELECT
    o.total_orders,
    o.delivered_orders,
    ROUND(
        o.delivered_orders * 100.0 /
        o.total_orders, 2
    ) AS delivered_percentage,
    ROUND(
        o.canceled_orders * 100.0 /
        o.total_orders, 2
    ) AS cancellation_rate,
    p.total_payment_value,
    p.average_payment_per_order,
    i.total_items,
    i.total_item_value,
    i.total_freight,
    ROUND(
        i.total_freight * 100.0 /
        i.total_item_value, 2
    ) AS freight_percentage,
    l.average_delivery_days,
    ROUND(
        l.late_orders * 100.0 /
        l.orders_with_delivery_date, 2
    ) AS late_delivery_rate
FROM order_kpis o
CROSS JOIN payment_kpis p
CROSS JOIN item_kpis i
CROSS JOIN logistics_kpis l;

-- Results:
-- Total orders: 99441.
-- Delivered orders: 96478 (97.02%).
-- Cancellation rate: 0.63%.
-- Total payment value: 16008872.12 BRL.
-- Average payment per order: 160.99 BRL.
-- Total items: 112650.
-- Total item value: 13591643.70 BRL.
-- Total freight value: 2251909.54 BRL.
-- Freight-to-item value ratio: 16.57%.
-- Average delivery time: 12.56 days.
-- Late delivery rate: 6.77%.
-- All KPIs match previous analysis results.

-- Business insight:
-- The executive overview provides a consolidated
-- view of commercial, economic and logistics performance.
-- These KPIs establish a baseline for business
-- performance monitoring and decision-making.
-- The results will support the development
-- and validation of the Power BI dashboard.


-- 2. Business concentration analysis

WITH product_values AS (
    SELECT
        product_id,
        SUM(price) AS total_item_value
    FROM order_items
    GROUP BY product_id
),

seller_values AS (
    SELECT
        seller_id,
        SUM(price) AS total_item_value
    FROM order_items
    GROUP BY seller_id
),

ranked_products AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            ORDER BY total_item_value DESC, product_id
        ) AS position
    FROM product_values
),

ranked_sellers AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            ORDER BY total_item_value DESC, seller_id
        ) AS position
    FROM seller_values
)

SELECT
    'Products' AS analysis_category,
    COUNT(*) AS total_entities,
    SUM(total_item_value) AS total_value,
    SUM(total_item_value) FILTER (
        WHERE position <= 10
    ) AS top_10_value,
    ROUND(
        SUM(total_item_value) FILTER (
            WHERE position <= 10
        ) * 100.0 /
        SUM(total_item_value), 2
    ) AS top_10_concentration_percentage
FROM ranked_products

UNION ALL

SELECT
    'Sellers',
    COUNT(*),
    SUM(total_item_value),
    SUM(total_item_value) FILTER (
        WHERE position <= 10
    ),
    ROUND(
        SUM(total_item_value) FILTER (
            WHERE position <= 10
        ) * 100.0 /
        SUM(total_item_value), 2
    )
FROM ranked_sellers;

-- Results:
-- Total unique products: 32951.
-- Top 10 product value: 450770.75 BRL.
-- Top 10 product concentration: 3.32%.
-- Total unique sellers: 3095.
-- Top 10 seller value: 1787241.74 BRL.
-- Top 10 seller concentration: 13.15%.
-- Total registered item value: 13591643.70 BRL.

-- Business insight:
-- Economic value is distributed across a large
-- number of products and sellers.
-- The top 10 sellers account for a larger share
-- of total item value than the top 10 products.
-- Most registered item value is generated
-- outside the top 10 entities in both categories.
-- Additional concentration metrics are required
-- to assess economic dependency and business risk.


-- 3. Logistics improvement opportunities
-- 3.1. Late order priority classification

WITH payments_per_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment
    FROM order_payments
    GROUP BY order_id
),

late_orders AS (
    SELECT
        o.order_id,
        p.total_payment,
        o.order_delivered_customer_date::DATE -
        o.order_estimated_delivery_date::DATE
            AS delay_days
    FROM orders o
    INNER JOIN payments_per_order p
        ON o.order_id = p.order_id
    WHERE o.order_delivered_customer_date::DATE >
          o.order_estimated_delivery_date::DATE
),

priority_classification AS (
    SELECT
        *,
        CASE
            WHEN delay_days >= 7
                AND total_payment >= 200
                THEN 'High priority'
            WHEN delay_days >= 7
                OR total_payment >= 200
                THEN 'Medium priority'
            ELSE 'Low priority'
        END AS priority_level
    FROM late_orders
)

SELECT
    priority_level,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM late_orders), 2
    ) AS order_percentage,
    SUM(total_payment) AS total_payment_value,
    ROUND(AVG(total_payment), 2) AS average_payment,
    ROUND(AVG(delay_days), 2) AS average_delay_days
FROM priority_classification
GROUP BY priority_level
ORDER BY CASE priority_level
    WHEN 'High priority' THEN 1
    WHEN 'Medium priority' THEN 2
    ELSE 3
END;

-- Results:
-- High priority: 796 orders (12.18%).
-- Total payment value: 354515.05 BRL.
-- Average payment: 445.37 BRL.
-- Average delay: 18.64 days.

-- Medium priority: 3248 orders (49.71%).
-- Total payment value: 557946.37 BRL.
-- Average payment: 171.78 BRL.
-- Average delay: 14.43 days.

-- Low priority: 2490 orders (38.11%).
-- Total payment value: 238448.33 BRL.
-- Average payment: 95.76 BRL.
-- Average delay: 3.08 days.

-- Total late orders analyzed: 6534.

-- Business insight:
-- Priority classification supports a structured
-- approach to logistics incident investigation.
-- High-priority orders represent a relatively
-- small group with substantial economic value
-- and extended delivery delays.
-- This framework could support the development
-- of future automated incident management processes.
-- Classification thresholds are exploratory
-- and require business validation.
-- Associated payment values do not represent losses.


-- 4. Business growth opportunities
-- 4.1. Cross-selling scenario analysis

WITH items_per_order AS (
    SELECT
        order_id,
        COUNT(*) AS total_items
    FROM order_items
    GROUP BY order_id
),

payments_per_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment
    FROM order_payments
    GROUP BY order_id
),

order_metrics AS (
    SELECT
        COUNT(*) FILTER (
            WHERE i.total_items = 1
        ) AS single_item_orders,

        AVG(p.total_payment) FILTER (
            WHERE i.total_items = 1
        ) AS average_single_payment,

        AVG(p.total_payment) FILTER (
            WHERE i.total_items > 1
        ) AS average_multiple_payment

    FROM items_per_order i
    INNER JOIN payments_per_order p
        ON i.order_id = p.order_id
),

conversion_scenarios AS (
    SELECT *
    FROM (
        VALUES (0.01), (0.05), (0.10)
    ) AS scenarios(conversion_rate)
)

SELECT
    conversion_rate * 100 AS conversion_percentage,

    ROUND(
        single_item_orders * conversion_rate
    ) AS estimated_converted_orders,

    ROUND(
        average_single_payment, 2
    ) AS average_single_payment,

    ROUND(
        average_multiple_payment, 2
    ) AS average_multiple_payment,

    ROUND(
        average_multiple_payment -
        average_single_payment, 2
    ) AS average_payment_difference,

    ROUND(
        single_item_orders * conversion_rate *
        (average_multiple_payment -
         average_single_payment), 2
    ) AS potential_additional_payment_value

FROM order_metrics
CROSS JOIN conversion_scenarios
ORDER BY conversion_rate;

-- Results:
-- Average single-item payment: 150.77 BRL.
-- Average multiple-item payment: 249.76 BRL.
-- Average payment difference: 98.99 BRL.

-- Scenario 1 - 1% conversion:
-- Estimated converted orders: 889.
-- Potential additional payment value: 87961.13 BRL.

-- Scenario 2 - 5% conversion:
-- Estimated converted orders: 4443.
-- Potential additional payment value: 439805.65 BRL.

-- Scenario 3 - 10% conversion:
-- Estimated converted orders: 8886.
-- Potential additional payment value: 879611.31 BRL.

-- Business insight:
-- Cross-selling strategies could potentially
-- increase average order payment values.
-- Even relatively low conversion rates may
-- represent significant economic opportunities.
-- These scenarios are hypothetical and assume
-- that converted orders reach the observed
-- average payment value of multiple-item orders.
-- Results do not represent revenue forecasts,
-- guaranteed growth or profitability.
-- Further business validation is required.


-- =====================================================
-- 5. STRATEGIC CONCLUSIONS AND BUSINESS RECOMMENDATIONS
-- =====================================================

-- 5.1. Commercial performance monitoring
-- Establish a centralized KPI dashboard to monitor
-- order volumes, payment values, cancellation rates
-- and delivery performance.
-- Use historical results as a performance baseline.

-- 5.2. Payment optimization
-- Credit cards represent the dominant payment method.
-- Multiple-installment payments are associated
-- with higher average payment values.
-- Monitor payment preferences and evaluate
-- potential improvements in payment flexibility.

-- 5.3. Logistics optimization
-- Higher freight costs are associated with
-- longer average delivery times.
-- Investigate geographical distance, product
-- characteristics and shipping complexity.
-- Identify opportunities to improve delivery
-- efficiency and reduce logistics incidents.

-- 5.4. Incident management and prioritization
-- 796 late orders were classified as high priority.
-- These orders have an average delay of 18.64 days
-- and an associated payment value of 354515.05 BRL.
-- Evaluate a rule-based incident prioritization
-- framework to support future process automation.

-- 5.5. Product and seller performance
-- The top 10 products account for 3.32% of
-- total registered item value.
-- The top 10 sellers account for 13.15%.
-- Monitor commercial concentration and evaluate
-- performance using multiple business indicators.

-- 5.6. Cross-selling opportunities
-- Multiple-item orders have higher average
-- payment values than single-item orders.
-- Evaluate product recommendations, complementary
-- product bundles and cross-selling strategies.
-- A hypothetical 5% conversion scenario represents
-- 439805.65 BRL in potential additional payment value.
-- Additional costs and profitability must be assessed.

-- =====================================================
-- LIMITATIONS AND FUTURE WORK
-- =====================================================

-- The analysis is based on historical data.
-- Identified associations do not establish causality.
-- Monetary values do not represent net revenue
-- or business profitability.
-- Priority thresholds are exploratory.
-- Scenario analysis does not constitute a forecast.
-- Additional product, customer, seller and geographic
-- data could support more detailed investigations.
-- Further business validation is required before
-- implementing the proposed recommendations.

-- =====================================================
-- FINAL PROJECT CONCLUSION - SQL PHASE
-- =====================================================

-- PostgreSQL was used to develop a relational
-- database, validate data quality and perform
-- basic, advanced and strategic business analysis.
-- Previous Excel findings were reproduced and
-- extended through integrated data analysis.
-- The project identifies opportunities in commercial
-- growth, logistics optimization and process improvement.
-- The results provide a foundation for developing
-- an interactive Business Intelligence dashboard.

-- =====================================================
-- END OF PHASE 4 - SQL & BUSINESS ANALYSIS
-- =====================================================