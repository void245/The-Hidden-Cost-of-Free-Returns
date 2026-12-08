# The Hidden Cost of Free Returns

**A PostgreSQL business analysis of e-commerce returns, refunds and product
profitability.**

This SQL-first analytics project examines a synthetic global e-commerce dataset
covering 2024–2026. It investigates where returns and refunds put pressure on
product economics, and which actions could be tested to reduce that pressure.

## Project highlights

- Built a PostgreSQL `raw` → `staging` workflow for five related CSV tables.
- Profiled data quality and checked financial and referential consistency.
- Analysed return behaviour by reason, category, product, country and customer
  segment.
- Avoided join fanout by aggregating returns at the order-item level before
  joining to sales data.
- Modelled return-related gross-profit erosion as a clearly qualified proxy.

## Selected findings

| Measure | Result |
|---|---:|
| Delivered-unit return rate | **8.01%** |
| Recorded refunds | **$410,427.05** |
| Apparel unit return rate | **15.34%** |
| Apparel gross-profit-proxy erosion | **20.71%** |
| Estimated avoided Apparel wrong-size refunds in a 15% reduction scenario | **$5,913.27** |

Apparel is the clearest area for investigation, particularly sizing and product
information. These are dataset observations, not proof of causes or guaranteed
savings. All data is synthetic and does not represent a real company.

## Repository structure

```text
.
├── data/
│   ├── README.md
│   └── *.csv
├── documentation/
│   └── project-report.md
├── sql/
│   ├── 01_create_raw_tables.sql
│   ├── 02_data_profiling.sql
│   ├── 03_raw_data_quality_checks.sql
│   ├── 04_create_staging_tables.sql
│   ├── 05_add_constraints_and_indexes.sql
│   ├── 06_financial_reconciliation.sql
│   ├── 07_overall_return_analysis.sql
│   ├── 08_product_category_country_analysis.sql
│   ├── 09_inventory_and_product_profitability.sql
│   └── 10_category_customer_scenario_analysis.sql
└── README.md
```

## Run the analysis

**Requirements:** PostgreSQL and pgAdmin (or another PostgreSQL client).

1. Create a new database named `returns_analysis`.
2. Open that database in pgAdmin and run
   [`01_create_raw_tables.sql`](sql/01_create_raw_tables.sql) once. It creates
   the `raw` schema and empty tables.
3. Import each CSV from [`data/`](data/) into its matching `raw` table using
   pgAdmin's Import/Export tool. Use CSV format, UTF-8 encoding and enable
   **Header**. Do not create new tables during import.
4. Run the rest in order:
   - `02_data_profiling.sql` and `03_raw_data_quality_checks.sql`
   - `04_create_staging_tables.sql` and `05_add_constraints_and_indexes.sql`
   - `06_financial_reconciliation.sql`
   - `07_overall_return_analysis.sql` through
     `10_category_customer_scenario_analysis.sql`

The numbered scripts capture table setup, profiling, validation, staging,
financial reconciliation and analysis. Query results are returned in pgAdmin;
no separate dashboard is required to reproduce the analysis.

## Data model and metric notes

The project uses `customers`, `products`, `orders`, `order_items` and `returns`.
Product-level sales are measured at the order-item grain. Return events are
aggregated by `order_item_id` before joining to sales to prevent multiplied
rows and inflated totals.

The unit return rate uses returned units divided by delivered units sold.
Profitability results are gross-profit proxies: actual shipping, reverse
logistics, payment-processing and other operating costs are unavailable.
Restocked inventory is treated as an assumption in the recovery scenario, not
as confirmed cash or resale value.

For detailed methodology, findings, recommendations and limitations, see the
[project report](documentation/project-report.md). Dataset provenance and import
details are in [`data/README.md`](data/README.md).
