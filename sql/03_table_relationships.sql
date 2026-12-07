-- =====================================================
-- OLIST E-COMMERCE
-- Phase 4: SQL & Business Analysis
-- 03 - Table Relationships
-- Database: olist_ecommerce
-- PostgreSQL 16
-- =====================================================


-- 1. Foreign key constraint - Order Payments

ALTER TABLE order_payments
ADD CONSTRAINT fk_payments_orders
FOREIGN KEY (order_id)
REFERENCES orders (order_id);


-- 2. Foreign key constraint - Order Items

ALTER TABLE order_items
ADD CONSTRAINT fk_items_orders
FOREIGN KEY (order_id)
REFERENCES orders (order_id);


-- 3. Foreign key constraints validation

SELECT
    constraint_name,
    table_name,
    constraint_type
FROM information_schema.table_constraints
WHERE constraint_type = 'FOREIGN KEY'
    AND table_schema = 'public'
    AND table_name IN ('order_payments', 'order_items')
ORDER BY table_name;

-- Results:
-- Foreign key fk_items_orders confirmed.
-- Foreign key fk_payments_orders confirmed.
-- Both foreign key constraints are registered
-- successfully in PostgreSQL.


-- 4. Relationship coverage validation

SELECT
    'Orders without payments' AS validation,
    COUNT(*) AS total_orders
FROM orders o
LEFT JOIN order_payments p
    ON o.order_id = p.order_id
WHERE p.order_id IS NULL

UNION ALL

SELECT
    'Orders without items',
    COUNT(*)
FROM orders o
LEFT JOIN order_items i
    ON o.order_id = i.order_id
WHERE i.order_id IS NULL;

-- Results:
-- Orders without payments: 1
-- Orders without items: 775
-- Results match the expected relationship coverage.
-- Missing related records do not violate
-- foreign key constraints.
-- Further analysis of order status is required.


-- =====================================================
-- TABLE RELATIONSHIPS - FINAL CONCLUSIONS
-- =====================================================
-- Two one-to-many relationships established.
-- Orders is the central table of the relational model.
-- Foreign key constraints successfully created.
-- Referential integrity confirmed.
-- No orphan payment or item records detected.
-- One order has no associated payment records.
-- 775 orders have no associated item records.
-- An Entity-Relationship Diagram (ERD) was generated.
-- The relational model is ready for business analysis.
-- =====================================================