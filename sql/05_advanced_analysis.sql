-- =====================================================
-- OLIST E-COMMERCE
-- Phase 4: SQL & Business Analysis
-- 05 - Advanced Analysis
-- Database: olist_ecommerce
-- PostgreSQL 16
-- =====================================================


-- 1. Monthly payment value evolution

SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp)::DATE
        AS order_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(p.order_id) AS payment_records,
    SUM(p.payment_value) AS total_payment_value,
    ROUND(
        SUM(p.payment_value) /
        COUNT(DISTINCT o.order_id), 2
    ) AS average_payment_per_order
FROM orders o
INNER JOIN order_payments p
    ON o.order_id = p.order_id
GROUP BY order_month
ORDER BY order_month ASC;

-- Results:
-- Total orders with payments: 99440.
-- Total payment records: 103886.
-- Total payment value: 16008872.12 BRL.
-- Recorded months: 25.
-- Peak month: November 2017.
-- Peak monthly payment value: 1194882.80 BRL.
-- Orders with payments in peak month: 7544.
-- All aggregated totals match previous validation results.
-- One order without payment records was excluded.

-- Business insight:
-- Monthly payment values show an overall upward
-- trend during 2017.
-- November 2017 recorded the highest order volume
-- and total payment value.
-- Payment values remained relatively stable
-- between January and August 2018.
-- Months with very low order volumes should
-- be interpreted with caution.
-- Payment values are grouped by order purchase date,
-- not by actual payment date.


-- 2. Month-over-month payment value growth

WITH monthly_payments AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp)::DATE
            AS order_month,
        SUM(p.payment_value) AS total_payment_value
    FROM orders o
    INNER JOIN order_payments p
        ON o.order_id = p.order_id
    GROUP BY order_month
),

monthly_comparison AS (
    SELECT
        order_month,
        total_payment_value,
        LAG(order_month) OVER (
            ORDER BY order_month
        ) AS previous_month,
        LAG(total_payment_value) OVER (
            ORDER BY order_month
        ) AS previous_month_value
    FROM monthly_payments
)

SELECT
    order_month,
    total_payment_value,
    previous_month_value,
    CASE
        WHEN previous_month =
             (order_month - INTERVAL '1 month')::DATE
        THEN ROUND(
            (total_payment_value - previous_month_value)
            / NULLIF(previous_month_value, 0) * 100, 2
        )
        ELSE NULL
    END AS monthly_growth_percentage
FROM monthly_comparison
ORDER BY order_month;

-- Results:
-- February 2017 growth: 110.78%.
-- March 2017 growth: 54.11%.
-- November 2017 growth: 53.25%.
-- December 2017 decline: -26.49%.
-- January 2018 growth: 26.94%.
-- Extreme growth rates were identified at the
-- beginning and end of the recorded period.
-- Non-consecutive months are excluded from
-- month-over-month growth calculations.

-- Business insight:
-- Monthly payment values show strong growth during 2017
-- and more moderate fluctuations from January
-- to August 2018.
-- November 2017 recorded significant economic growth,
-- followed by a decline in December.
-- Extreme percentage changes should be interpreted
-- with caution due to unusually low payment volumes
-- and potentially incomplete data coverage.


-- 3. Payment value by order composition

WITH items_per_order AS (
    SELECT
        order_id,
        COUNT(*) AS total_items,
        SUM(price) AS total_item_value,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY order_id
),

payments_per_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment
    FROM order_payments
    GROUP BY order_id
)

SELECT
    CASE
        WHEN i.total_items = 1 THEN 'Single-item order'
        ELSE 'Multiple-item order'
    END AS order_category,
    COUNT(*) AS total_orders,
    ROUND(AVG(i.total_items), 2) AS average_items,
    ROUND(AVG(i.total_item_value), 2) AS average_item_value,
    ROUND(AVG(i.total_freight), 2) AS average_freight,
    ROUND(AVG(p.total_payment), 2) AS average_payment
FROM orders o
INNER JOIN items_per_order i
    ON o.order_id = i.order_id
INNER JOIN payments_per_order p
    ON o.order_id = p.order_id
GROUP BY order_category
ORDER BY total_orders DESC;

-- Results:
-- Single-item orders: 88863.
-- Average item value per order: 130.38 BRL.
-- Average freight per order: 20.37 BRL.
-- Average payment per order: 150.77 BRL.
-- Multiple-item orders: 9802.
-- Average number of items: 2.43.
-- Average item value per order: 204.62 BRL.
-- Average freight per order: 45.09 BRL.
-- Average payment per order: 249.76 BRL.
-- Total orders analyzed: 98665.
-- One multi-item order without payment was excluded.

-- Business insight:
-- Multiple-item orders have an approximately
-- 66% higher average payment value.
-- However, average freight costs are also
-- approximately 121% higher.
-- These findings highlight potential opportunities
-- for cross-selling and logistics optimization.
-- Further analysis is required to assess profitability.


-- 4. Freight cost and delivery time analysis

WITH freight_per_order AS (
    SELECT
        order_id,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY order_id
),

delivery_analysis AS (
    SELECT
        o.order_id,
        f.total_freight,
        EXTRACT(EPOCH FROM (
            o.order_delivered_customer_date -
            o.order_purchase_timestamp
        )) / 86400 AS delivery_days,
        NTILE(4) OVER (
            ORDER BY f.total_freight, o.order_id
        ) AS freight_quartile
    FROM orders o
    INNER JOIN freight_per_order f
        ON o.order_id = f.order_id
    WHERE o.order_delivered_customer_date IS NOT NULL
)

SELECT
    freight_quartile,
    COUNT(*) AS total_orders,
    MIN(total_freight) AS minimum_freight,
    MAX(total_freight) AS maximum_freight,
    ROUND(AVG(total_freight), 2) AS average_freight,
    ROUND(AVG(delivery_days), 2) AS average_delivery_days
FROM delivery_analysis
GROUP BY freight_quartile
ORDER BY freight_quartile;

-- Results:
-- Total orders analyzed: 96476.
-- Each quartile contains 24119 orders.
-- Q1: average freight 10.45 BRL,
--     average delivery time 7.77 days.
-- Q2: average freight 15.46 BRL,
--     average delivery time 12.96 days.
-- Q3: average freight 19.79 BRL,
--     average delivery time 14.04 days.
-- Q4: average freight 45.44 BRL,
--     average delivery time 15.47 days.
-- Maximum freight value: 1794.96 BRL.

-- Business insight:
-- Higher freight costs are associated with
-- longer average delivery times.
-- Orders in the highest freight quartile take
-- approximately twice as long to arrive as
-- orders in the lowest quartile.
-- These findings highlight potential opportunities
-- for logistics optimization.
-- Further analysis of geographical distance,
-- product characteristics and shipping complexity
-- is required to explain this relationship.
-- This association does not establish causality.


-- 5. Economic analysis of delivery delays

WITH payments_per_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment
    FROM order_payments
    GROUP BY order_id
),

items_per_order AS (
    SELECT
        order_id,
        SUM(price) AS total_item_value,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY order_id
),

delivery_analysis AS (
    SELECT
        o.order_id,
        CASE
            WHEN o.order_delivered_customer_date::DATE <
                 o.order_estimated_delivery_date::DATE
                THEN 'Early delivery'
            WHEN o.order_delivered_customer_date::DATE =
                 o.order_estimated_delivery_date::DATE
                THEN 'On-time delivery'
            ELSE 'Late delivery'
        END AS delivery_status,
        p.total_payment,
        i.total_item_value,
        i.total_freight
    FROM orders o
    INNER JOIN payments_per_order p
        ON o.order_id = p.order_id
    INNER JOIN items_per_order i
        ON o.order_id = i.order_id
    WHERE o.order_delivered_customer_date IS NOT NULL
)

SELECT
    delivery_status,
    COUNT(*) AS total_orders,
    SUM(total_payment) AS total_payment_value,
    ROUND(AVG(total_payment), 2) AS average_payment,
    ROUND(AVG(total_item_value), 2) AS average_item_value,
    ROUND(AVG(total_freight), 2) AS average_freight
FROM delivery_analysis
GROUP BY delivery_status
ORDER BY total_orders DESC;

-- Results:
-- Early delivery: 88649 orders.
-- Total payment value: 14070140.55 BRL.
-- Average payment: 158.72 BRL.
-- Average freight: 22.62 BRL.

-- On-time delivery: 1292 orders.
-- Total payment value: 200781.13 BRL.
-- Average payment: 155.40 BRL.
-- Average freight: 21.47 BRL.

-- Late delivery: 6534 orders.
-- Total payment value: 1150909.75 BRL.
-- Average payment: 176.14 BRL.
-- Average freight: 25.25 BRL.

-- Total orders analyzed: 96475.
-- One late order without payment was excluded.

-- Business insight:
-- Late orders have the highest average payment
-- value and average freight cost.
-- More than 1.15 million BRL in payment value
-- is associated with late deliveries.
-- These findings highlight the importance of
-- investigating logistics performance.
-- Associated payment values do not represent
-- financial losses.
-- This association does not establish causality.


-- 6. Product and seller performance analysis
-- 6.1. Top 10 products by total item value

WITH product_performance AS (
    SELECT
        product_id,
        COUNT(*) AS total_items,
        COUNT(DISTINCT order_id) AS total_orders,
        SUM(price) AS total_item_value,
        ROUND(AVG(price), 2) AS average_price,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY product_id
),

ranked_products AS (
    SELECT
        *,
        RANK() OVER (
            ORDER BY total_item_value DESC
        ) AS product_rank
    FROM product_performance
)

SELECT
    product_rank,
    product_id,
    total_items,
    total_orders,
    total_item_value,
    average_price,
    total_freight
FROM ranked_products
WHERE product_rank <= 10
ORDER BY product_rank, product_id;

-- Results:
-- The highest-ranked product records a total
-- item value of 63885.00 BRL across 195 units.
-- The third-ranked product records only 35 units,
-- with an average price of 1397.12 BRL.
-- The tenth-ranked product records 527 units,
-- with an average price of 71.36 BRL.

-- Business insight:
-- Higher unit volumes do not necessarily lead
-- to higher total item values.
-- High-priced products can generate significant
-- economic value despite lower unit volumes.
-- Product performance should be evaluated using
-- both unit volume and monetary indicators.
-- Product names and categories are not available
-- in the current relational model.
-- Registered item values do not represent net revenue.


-- 6.2. Top 10 sellers by total item value

WITH seller_performance AS (
    SELECT
        seller_id,
        COUNT(*) AS total_items,
        COUNT(DISTINCT order_id) AS total_orders,
        COUNT(DISTINCT product_id) AS unique_products,
        SUM(price) AS total_item_value,
        ROUND(AVG(price), 2) AS average_price,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY seller_id
),

ranked_sellers AS (
    SELECT
        *,
        RANK() OVER (
            ORDER BY total_item_value DESC
        ) AS seller_rank
    FROM seller_performance
)

SELECT
    seller_rank,
    seller_id,
    total_items,
    total_orders,
    unique_products,
    total_item_value,
    average_price,
    total_freight
FROM ranked_sellers
WHERE seller_rank <= 10
ORDER BY seller_rank, seller_id;

-- Results:
-- The highest-ranked seller records a total
-- item value of 229472.63 BRL.
-- Seller 2 records 23 unique products,
-- with an average item price of 543.36 BRL.
-- Seller 3 records 399 unique products,
-- with an average item price of 100.89 BRL
-- and a total of 1987 registered items.

-- Business insight:
-- High-performing sellers display different
-- commercial profiles.
-- Some achieve high total item values through
-- higher-priced products, while others rely
-- on higher item volumes and product diversity.
-- Seller performance should be evaluated using
-- multiple economic and operational indicators.
-- Profitability cannot be determined from
-- the currently available data.

-- =====================================================
-- ADVANCED ANALYSIS - FINAL CONCLUSIONS
-- =====================================================

-- 1. Monthly economic performance
-- Monthly payment values show an overall upward
-- trend during 2017, reaching their highest level
-- in November 2017.

-- 2. Monthly growth
-- Economic activity shows strong growth during 2017
-- and more moderate fluctuations during the first
-- eight months of 2018.

-- 3. Order composition
-- Multiple-item orders have an approximately
-- 66% higher average payment value and
-- 121% higher average freight cost.

-- 4. Freight and delivery performance
-- Higher freight costs are associated with
-- longer average delivery times.
-- Orders in the highest freight quartile take
-- approximately twice as long to arrive as
-- orders in the lowest quartile.

-- 5. Economic relevance of delivery delays
-- Late orders have higher average payment
-- values and freight costs.
-- More than 1.15 million BRL in payment value
-- is associated with late deliveries.

-- 6. Product and seller performance
-- Higher item volumes do not necessarily
-- result in higher total item values.
-- Product and seller performance should be
-- evaluated using multiple indicators.

-- Methodological considerations:
-- CTEs, JOINs and window functions were used.
-- Aggregation at order level prevents
-- duplication of monetary values.
-- Identified associations do not establish causality.
-- Registered monetary values do not represent
-- net revenue, profitability or financial losses.
-- Further analysis is required to explain
-- the identified business patterns.

-- =====================================================
-- END OF ADVANCED ANALYSIS
-- =====================================================