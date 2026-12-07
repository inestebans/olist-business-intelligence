-- =====================================================
-- OLIST E-COMMERCE BUSINESS INTELLIGENCE PROJECT
-- 07. Power BI Data Preparation
-- =====================================================

-- Objective:
-- Prepare analytical datasets for Power BI using
-- efficient PostgreSQL queries and database views.

-- This script supports complex calculations that
-- are more efficiently performed in SQL than in DAX.

-- =====================================================
-- 1. Freight Quartile Classification
-- =====================================================
-- Freight quartiles for Power BI
-- Aggregate freight values at order level
-- and classify eligible orders into four quartiles

WITH freight_per_order AS (
    SELECT
        order_id,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY order_id
),

eligible_orders AS (
    SELECT
        o.order_id,
        f.total_freight
    FROM orders o
    INNER JOIN freight_per_order f
        ON o.order_id = f.order_id
    WHERE o.order_delivered_customer_date IS NOT NULL
)

SELECT
    order_id,
    total_freight,
    NTILE(4) OVER (
        ORDER BY total_freight, order_id
    ) AS freight_quartile
FROM eligible_orders;

-- =====================================================
-- 2. Create Freight Quartiles View
-- =====================================================

CREATE OR REPLACE VIEW vw_freight_quartiles AS

WITH freight_per_order AS (
    SELECT
        order_id,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY order_id
),

eligible_orders AS (
    SELECT
        o.order_id,
        f.total_freight
    FROM orders o
    INNER JOIN freight_per_order f
        ON o.order_id = f.order_id
    WHERE o.order_delivered_customer_date IS NOT NULL
)

SELECT
    order_id,
    total_freight,
    NTILE(4) OVER (
        ORDER BY total_freight, order_id
    ) AS freight_quartile
FROM eligible_orders;

-- =====================================================
-- 3. Validate Freight Quartile Distribution
-- =====================================================

SELECT
    freight_quartile,
    COUNT(*) AS total_orders,
    ROUND(AVG(total_freight), 2) AS average_freight
FROM vw_freight_quartiles
GROUP BY freight_quartile
ORDER BY freight_quartile;

-- Results:
-- The view contains 96476 eligible orders.
-- Each freight quartile contains 24119 orders.
-- Average freight values range from 10.45 BRL
-- in Q1 to 45.44 BRL in Q4.
-- Results match the previous advanced SQL analysis.

-- Technical conclusion:
-- Freight quartile classification is performed
-- in PostgreSQL using NTILE(4) to avoid expensive
-- row-by-row calculations in Power BI.
-- The original database tables remain unchanged.

-- =====================================================
-- 4. Monthly Late Delivery Rate Validation
-- =====================================================
-- Validate the September 2016 late delivery rate

SELECT
    COUNT(*) AS total_orders,

    COUNT(order_delivered_customer_date)
        AS orders_with_delivery_date,

    COUNT(*) FILTER (
        WHERE order_delivered_customer_date::date >
              order_estimated_delivery_date::date
    ) AS late_orders,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE order_delivered_customer_date::date >
                  order_estimated_delivery_date::date
        ) /
        NULLIF(COUNT(order_delivered_customer_date), 0),
        2
    ) AS late_delivery_rate

FROM orders
WHERE order_purchase_timestamp >= '2016-09-01'
  AND order_purchase_timestamp < '2016-10-01';

  -- Results:
-- September 2016 contains only 4 registered orders.
-- Only 1 order has a recorded delivery date.
-- This order was delivered after the estimated date,
-- resulting in a late delivery rate of 100%.

-- Analytical limitation:
-- The 100% late delivery rate is mathematically correct
-- but is not representative due to the small sample size.
-- Low-volume periods should be interpreted with caution.
-- Original records remain unchanged.

-- =====================================================
-- 5. Business Opportunities Data Preparation
-- =====================================================

-- 5.1. Order-level economic and logistics indicators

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
        COUNT(*) AS total_items,
        SUM(price) AS total_item_value,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY order_id
)

SELECT
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    p.total_payment,
    i.total_items,
    i.total_item_value,
    i.total_freight,

    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL
        THEN o.order_delivered_customer_date::date
             - o.order_estimated_delivery_date::date
    END AS delivery_delay_days,

    CASE
        WHEN i.total_items = 1 THEN 'Single item'
        WHEN i.total_items > 1 THEN 'Multiple items'
        ELSE 'No items'
    END AS order_composition

FROM orders o
LEFT JOIN payments_per_order p
    ON o.order_id = p.order_id
LEFT JOIN items_per_order i
    ON o.order_id = i.order_id;


-- =====================================================
-- 5.2. Create Business Opportunities View
-- =====================================================

CREATE OR REPLACE VIEW vw_business_opportunities AS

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
        COUNT(*) AS total_items,
        SUM(price) AS total_item_value,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY order_id
),

order_indicators AS (
    SELECT
        o.order_id,
        p.total_payment,
        i.total_items,
        i.total_item_value,
        i.total_freight,

        CASE
            WHEN o.order_delivered_customer_date IS NOT NULL
            THEN o.order_delivered_customer_date::date
                 - o.order_estimated_delivery_date::date
        END AS delivery_delay_days,

        CASE
            WHEN i.total_items = 1 THEN 'Single item'
            WHEN i.total_items > 1 THEN 'Multiple items'
            ELSE 'No items'
        END AS order_composition

    FROM orders o
    LEFT JOIN payments_per_order p
        ON o.order_id = p.order_id
    LEFT JOIN items_per_order i
        ON o.order_id = i.order_id
)

SELECT
    *,
    CASE
        WHEN delivery_delay_days > 0
            AND total_payment IS NOT NULL
        THEN
            CASE
                WHEN delivery_delay_days >= 7
                    AND total_payment >= 200
                    THEN 'High priority'
                WHEN delivery_delay_days >= 7
                    OR total_payment >= 200
                    THEN 'Medium priority'
                ELSE 'Low priority'
            END
        ELSE NULL
    END AS priority_level

FROM order_indicators;

-- =====================================================
-- 5.3. Validate Business Priority Classification
-- =====================================================

SELECT
    priority_level,
    COUNT(*) AS total_orders,
    ROUND(SUM(total_payment), 2) AS total_payment_value,
    ROUND(AVG(total_payment), 2) AS average_payment,
    ROUND(AVG(delivery_delay_days), 2) AS average_delay_days
FROM vw_business_opportunities
WHERE priority_level IS NOT NULL
GROUP BY priority_level
ORDER BY
    CASE priority_level
        WHEN 'High priority' THEN 1
        WHEN 'Medium priority' THEN 2
        WHEN 'Low priority' THEN 3
    END;

-- Results:
-- A total of 6534 late orders with payment records
-- were classified into three priority levels.

-- High priority: 796 orders, 354515.05 BRL.
-- Medium priority: 3248 orders, 557946.37 BRL.
-- Low priority: 2490 orders, 238448.33 BRL.

-- High-priority orders represent 12.18% of classified
-- orders and 30.80% of their total payment value.

-- Business insight:
-- Prioritizing high-value orders with significant
-- delays may help focus operational resources.

-- Payment values associated with delayed orders
-- do not represent confirmed financial losses.