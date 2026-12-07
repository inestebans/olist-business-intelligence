# Olist | E-commerce Business Intelligence & Strategic Analysis

An independent, end-to-end business intelligence portfolio project exploring historical Brazilian e-commerce orders (2016–2018) through Excel, PostgreSQL and Power BI. The project connects data quality, relational modeling and business analytics with actionable recommendations for commercial performance and logistics improvement.

![Executive Overview](images/01_Executive_Overview.png)

[View the complete dashboard (PDF)](powerbi/Olist_Business_Intelligence_Dashboard.pdf)

## Business objectives

- Establish a reliable baseline of commercial, payment and logistics performance.
- Identify payment preferences, order composition patterns and delivery issues.
- Explore opportunities for cross-selling and operational prioritization.
- Build a reusable analytical model and interactive decision-support dashboard.

## Dataset and scope

Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), published on Kaggle under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).

| Table | Grain | Records |
| --- | --- | ---: |
| `orders` | One row per order | 99,441 |
| `order_payments` | One row per payment sequence within an order | 103,886 |
| `order_items` | One row per item sequence within an order | 112,650 |

Only three source tables are used. Monetary values are in Brazilian reais (BRL). Monthly payment values are grouped by order purchase date, not transaction date. Raw datasets are not redistributed in this repository.

## Tools and workflow

1. **Excel and Power Query:** import, data type checks, data quality assessment, pivot tables, exploratory analysis and visualization.
2. **PostgreSQL 16 and SQL (pgAdmin):** relational schema, integrity checks, reproduction of Excel findings, advanced analysis and business scenarios.
3. **Power BI Desktop, Power Query and DAX:** analytical model, calculated measures, SQL view integration, year filtering and four dashboard pages.

### Data quality and relational modeling

The model uses `orders` as its central table, with one-to-many relationships to `order_payments` and `order_items`. Composite primary keys identify payment and item sequences. Foreign keys establish referential integrity.

![Entity relationship diagram](images/olist_entity_relationship_diagram.jpg)

Validation documented in the SQL scripts found no duplicate primary keys or orphan payment/item records. One order has no payment and 775 have no items. There are 2,965 missing customer delivery dates, including eight orders marked delivered; six canceled orders have a recorded delivery date. Two zero-installment records and three undefined payment-method records were retained rather than silently corrected.

Payments and items are aggregated separately to order level before joining, preventing multiplication of monetary values. SQL views prepare freight quartiles (`vw_freight_quartiles`) and order-level business indicators (`vw_business_opportunities`) for Power BI.

## Key performance indicators

| KPI | Full-period result |
| --- | ---: |
| Total orders | 99,441 |
| Delivered orders (status) | 96,478 |
| Delivered orders rate | 97.02% |
| Cancellation rate | 0.63% |
| Total payment value | R$16,008,872.12 |
| Average payment per order with payments | R$160.99 |
| Total items | 112,650 |
| Total item value | R$13,591,643.70 |
| Total freight value | R$2,251,909.54 |
| Freight-to-item value ratio | 16.57% |
| Average delivery time | 12.56 days |
| Late delivery rate | 6.77% |

Delivery timing metrics use orders with a recorded customer delivery date (96,476), whereas the delivered order rate uses order status across all orders. Delivery time uses elapsed time; punctuality compares calendar dates. See [KPI results](results/business_kpi_summary.csv).

## Dashboard and findings

### 1. Executive Overview

The overview consolidates order volume, payment value and delivery performance. Of orders with a recorded delivery date, 93.23% arrived on or before the estimated date. November 2017 recorded the highest order volume.

### 2. Commercial & Payment Analysis

![Commercial and payment analysis](images/02_Commercial_Payment_Analysis.png)

Credit cards account for 73.92% of payment records, followed by boleto (19.04%). Multiple installments account for 49.42% of payment records and have an approximately 75% higher average payment value than single-installment records. This is a record-level association, not evidence that installments cause higher spending.

### 3. Logistics Performance

![Logistics performance](images/03_Logistics_Performance.png)

The highest freight quartile averages 15.47 delivery days versus 7.77 in the lowest quartile. This association warrants investigation of geography, product characteristics and shipping complexity. Quartiles are fixed across the historical dataset. The monthly late-delivery chart displays only months with at least 100 orders with a recorded delivery date; the overall rate is not subject to that chart filter.

### 4. Business Opportunities

![Business opportunities](images/04_Business_Opportunities.png)

Among 6,534 late orders with payment records, 796 are classified as high priority, representing 12.18% of classified orders and 30.80% of their associated payment value (R$354,515.05). Their average delay is 18.64 calendar days.

The exploratory priority framework uses delay and payment thresholds:

| Priority | Rule (late orders with payments only) |
| --- | --- |
| High | Delay ≥ 7 days AND total payment ≥ R$200 |
| Medium | Exactly one of the two thresholds is met |
| Low | Neither threshold is met |

Multiple-item orders have an average payment of R$249.76, compared with R$150.77 for single-item orders with payments: approximately 66% higher.

## Strategic recommendations

- Evaluate product bundles and complementary product recommendations through controlled cross-selling experiments.
- Investigate drivers of longer delivery times in higher freight quartiles.
- Assess a rule-based incident prioritization framework as a potential foundation for future process automation.
- Establish regular KPI monitoring for commercial and logistics performance.

### Illustrative cross-selling scenarios

| Hypothetical conversion of single-item orders | Estimated converted orders | Potential additional payment value |
| ---: | ---: | ---: |
| 1% | 889 | R$87,961.13 |
| 5% | 4,443 | R$439,805.65 |
| 10% | 8,886 | R$879,611.31 |

These calculations assume that converted orders reach the observed average payment of multiple-item orders. Estimated counts are rounded for display; monetary estimates use unrounded inputs. They are illustrative scenarios, not forecasts or guaranteed financial gains. See [scenario results](results/cross_selling_opportunity_scenarios.csv).

## Repository structure

```text
olist-business-intelligence/
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_data_validation.sql
│   ├── 03_table_relationships.sql
│   ├── 04_basic_analysis.sql
│   ├── 05_advanced_analysis.sql
│   ├── 06_business_analysis.sql
│   └── 07_powerbi_data_preparation.sql
├── images/
│   ├── 01_Executive_Overview.png
│   ├── 02_Commercial_Payment_Analysis.png
│   ├── 03_Logistics_Performance.png
│   ├── 04_Business_Opportunities.png
│   └── olist_entity_relationship_diagram.jpg
├── powerbi/
│   └── Olist_Business_Intelligence_Dashboard.pdf
├── results/
│   ├── business_kpi_summary.csv
│   └── cross_selling_opportunity_scenarios.csv
└── README.md
```

The Excel workbooks, editable PBIX and full project documentation are maintained locally and are not included in this initial public release. The PDF and images provide static dashboard previews, not an interactive report.

## Reproduce the SQL analysis

**Requirements:** PostgreSQL 16, pgAdmin or another PostgreSQL client, and the original source CSV files.

1. Download and extract the [original Kaggle dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce).
2. Create a fresh database named `olist_ecommerce` and connect to it. Use the `public` schema.
3. Execute [`01_create_tables.sql`](sql/01_create_tables.sql).
4. Import the following CSV files into their matching tables before executing the validation script. In pgAdmin, right-click each table and choose Import/Export Data. Select Import, CSV, UTF-8, header enabled and comma delimiter. Preserve empty timestamp fields as SQL NULL and verify that the source columns match the target table order.

| Source CSV | Target table |
| --- | --- |
| `olist_orders_dataset.csv` | `orders` |
| `olist_order_payments_dataset.csv` | `order_payments` |
| `olist_order_items_dataset.csv` | `order_items` |

5. Execute the following scripts in order, reviewing validation outputs before proceeding:

| Script | Purpose |
| --- | --- |
| [02 — Data validation](sql/02_data_validation.sql) | Check row counts, missing values, monetary totals and referential integrity |
| [03 — Table relationships](sql/03_table_relationships.sql) | Establish foreign keys |
| [04 — Basic analysis](sql/04_basic_analysis.sql) | Explore orders, payments, deliveries and order composition |
| [05 — Advanced analysis](sql/05_advanced_analysis.sql) | Analyze growth, freight, products and sellers |
| [06 — Business analysis](sql/06_business_analysis.sql) | Calculate executive KPIs, priorities and cross-selling scenarios |
| [07 — Power BI preparation](sql/07_powerbi_data_preparation.sql) | Create and validate analytical views |

Scripts 01 and 03 create database objects and are intended for initial execution on a fresh database; they are not designed to be rerun unchanged. Comments record expected historical results.

### Power BI modeling approach

To build a new report, connect Power BI Desktop to your own PostgreSQL database using the PostgreSQL connector. Import the three base tables, and use the two analytical views for order-level enrichment through left joins on `order_id`. Create a calendar table linked to order purchase date, and one-to-many, single-direction relationships from orders to payments and items. Define DAX measures at the appropriate grain, validate against SQL outputs, and recreate the four dashboard pages using the published previews. Local server settings and credentials are not supplied. These notes describe the model, not a complete automated reproduction of the PBIX.

## Limitations

- Historical observations do not establish causal relationships or describe current Olist operations.
- Payment and item values are not net revenue, profit or confirmed financial losses.
- Missing dates, anomalous records and low-volume boundary months require careful interpretation.
- Product attributes, customer characteristics and geography are outside the three-table scope.
- Priority thresholds and cross-selling assumptions require business validation. The project does not implement a production automation system.

## Skills demonstrated

Data cleaning and validation · Relational modeling · SQL joins and CTEs · Window functions (`LAG`, `RANK`, `ROW_NUMBER`, `NTILE`) · SQL views · Power Query · DAX · KPI design · Dashboard development · Business analysis · Scenario analysis · Operational process improvement.

## Data attribution and usage

Original data: Olist, *Brazilian E-Commerce Public Dataset by Olist*, via [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). Original data are licensed under [Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International](https://creativecommons.org/licenses/by-nc-sa/4.0/).

The source data were imported, validated, aggregated and visualized for this independent educational portfolio project. Dataset adaptations in the published results and visualizations are shared under CC BY-NC-SA 4.0 to the extent that the source license applies. Commercial use of licensed material requires separate permission where applicable. No endorsement by or affiliation with Olist is implied. This notice does not grant a separate software license for the original SQL code.
