# Dataset

This folder contains the five CSV files used in the analysis. The data is
synthetic and represents no real people or organizations.

| File | Rows | Description |
|---|---:|---|
| `customers.csv` | 3,000 | Customer attributes and purchasing history |
| `products.csv` | 345 | Product details, categories and unit costs |
| `orders.csv` | 14,000 | Order dates, channels, values and status |
| `order_items.csv` | 29,671 | Product lines, quantities, discounts and costs |
| `returns.csv` | 2,433 | Return events, reasons, conditions and refunds |

**Coverage:** Global, 2024–2026. Financial fields include local-currency and
USD-converted values.

**Source:** [Global E-Commerce Orders & Returns Dataset](https://prime-levels.com/data-hub/global-ecommerce-orders-returns-2024-2026)

The tables are related by customer, order, product and order-item identifiers.
See the [project report](../documentation/project-report.md) for the full data
model and metric definitions.

When importing with pgAdmin, use the matching raw table, CSV format, UTF-8
encoding and enable the header option. The raw tables are defined in
[`sql/01_create_raw_tables.sql`](../sql/01_create_raw_tables.sql).
