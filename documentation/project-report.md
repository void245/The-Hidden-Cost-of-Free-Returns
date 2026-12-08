# The Hidden Cost of Free Returns
### A PostgreSQL Business Analysis of E-Commerce Returns, Refunds & Product Profitability

## 1. Project Overview

Revenue growth does not necessarily mean that an e-commerce business is becoming more profitable.

A business may generate strong sales while losing economic value through product returns, customer refunds, discounts, and inventory that cannot be recovered.

In this project, I investigated the following business question:

> **Which parts of an e-commerce business appear successful based on sales, but are actually experiencing significant financial erosion after returns and refunds?**

Using PostgreSQL, I analysed a synthetic global e-commerce dataset covering 2024–2026. The investigation focuses on return behaviour, product and category performance, customer segments, financial exposure, and potential return-prevention strategies.

The objective was not simply to calculate return rates. It was to understand where return-related financial pressure is concentrated and identify practical areas where management could intervene.

**Primary tools:** PostgreSQL, SQL, pgAdmin

**Project type:** SQL-first Data Analytics / Business Analysis

**Dataset:** Synthetic Global E-Commerce Orders & Returns dataset

---

## 2. Business Objectives

The analysis addresses five main objectives:

1. **Understand revenue versus economic value:** Examine merchandise revenue, discounts, product costs, refunds, and gross profit.
2. **Identify return-heavy products and categories:** Determine which products and categories experience disproportionately high returns.
3. **Understand return reasons:** Identify recurring customer-reported reasons and investigate where operational improvements may be possible.
4. **Analyse customer behaviour:** Compare one-time and repeat customers in terms of purchasing and return behaviour.
5. **Evaluate business interventions:** Estimate the potential financial impact of targeted return-prevention initiatives using explicit assumptions.

---

## 3. Dataset Overview

The dataset contains five relational CSV files.

| Dataset | Records | Description |
|---|---:|---|
| Customers | 3,000 | Customer information and purchasing history |
| Products | 345 | Product details, categories and unit costs |
| Orders | 14,000 | Order-level sales and financial information |
| Order Items | 29,671 | Individual product lines within orders |
| Returns | 2,433 | Return events, quantities, reasons and refunds |

The dataset contains multiple countries and currencies. Financial analysis uses USD-converted fields to support comparisons across markets.

**Important:** This is synthetic data created for analytical practice. Findings describe the dataset and should not be interpreted as the actual performance of a real company.

---

## 4. Data Model and Relationships

The project uses five related tables.

### Customers
One record per customer.

- Primary key: `customer_id`
- One customer can place multiple orders.
- One customer can have multiple return records.

### Orders
One record per order.

- Primary key: `order_id`
- Foreign key: `customer_id`
- Contains order date, sales channel, payment method, currency, order value and status.

### Order Items
One record per product line within an order.

- Primary key: `order_item_id`
- Foreign keys: `order_id`, `product_id`
- Contains quantity, unit price, discount, line total and product cost.

This is the primary table for product-level sales and profitability analysis.

### Products
One record per product.

- Primary key: `product_id`
- Contains product name, category, subcategory, brand, list price and unit cost.

### Returns
One record per return event.

- Primary key: `return_id`
- References the associated order, order item, product and customer.
- Contains return date, quantity returned, return reason, item condition, restocking status and refund amounts.

### Relationship summary

- Customers (1) → Orders (many)
- Orders (1) → Order Items (many)
- Products (1) → Order Items (many)
- Order Items (1) → Returns (many)
- Customers, Orders and Products also relate to Returns.

### Important analytical consideration: Join fanout

An order may contain multiple order items, and an order item may have multiple return events.

Joining these tables directly can multiply rows and inflate revenue, costs or refund amounts.

To prevent this, return records were aggregated by `order_item_id` before being joined to order-item-level analysis.

Metrics were calculated at their appropriate grain:

- Order-level metrics: Orders
- Product-level metrics: Order Items
- Return-level metrics: Returns
- Customer-level metrics: Customers and customer-level aggregates

---

## 5. PostgreSQL Implementation

The database was created as:

`returns_analysis`

Two schemas were used:

- `raw`: Original imported CSV data.
- `staging`: Typed and structured analytical tables.

### Data preparation

The CSV files were imported into the raw schema, initially treating columns as text.

The staging tables were then created with appropriate data types, including:

- Dates
- Numeric financial values
- Integer quantities
- Boolean fields
- Text identifiers

Primary keys, foreign keys and analytical indexes were added to the staging tables.

### Data-quality and validation checks

The project included checks for:

- Record counts and duplicate identifiers.
- Missing values and key-field completeness.
- Referential integrity between related tables.
- Return-to-order-item consistency.
- Financial reconciliation between order and order-item records.
- Currency conversion consistency.
- Product line calculations.

Four major financial reconciliation checks returned zero mismatched rows:

1. Order total calculation.
2. Local-to-USD order conversion.
3. Order-item line total calculation.
4. Order gross amount and discount reconciliation against order items.

The aggregate stored-versus-recalculated USD order total differed by approximately $0.92. This small discrepancy was retained as a precision/reconciliation note rather than treated as a material business difference.

---

## 6. Analytical Methodology and Metric Definitions

The project distinguishes between merchandise revenue, order value, refunds and gross profit.

### Merchandise revenue

Net merchandise revenue is calculated from delivered order-item line totals converted to USD.

This excludes shipping charges and taxes from merchandise revenue.

### Product cost

Product cost is calculated as:

`SUM(quantity × unit_cost_usd)`

This is important because one order-item row can represent multiple units.

### Gross profit

For the delivered merchandise analysis:

`Gross Profit = Net Merchandise Revenue − Product Cost`

### Return rate

The primary unit return rate uses delivered units as the denominator:

`Unit Return Rate = Returned Units / Delivered Units Sold × 100`

This denominator is appropriate because the dataset specifies that returns exist only for delivered orders.

### Refund exposure

Refund exposure is the sum of recorded USD refunds associated with return events.

A refund is a financial event; a physical return is an inventory event. They should not be treated as interchangeable.

### Gross profit erosion proxy

The project estimates return-related gross profit erosion using:

`Gross Profit Erosion = (Refunds − Assumed Inventory Recovery) / Pre-return Gross Profit × 100`

Inventory recovery is based on the original product cost of restocked returned units.

This is a scenario-based proxy, not an audited profit measure.

### Important financial limitations

The dataset does not provide actual outbound shipping expenses, reverse-logistics expenses, warehouse handling costs, payment-processing fees or other operating expenses.

The shipping fee in the order table represents the amount charged to the customer, not the company's actual shipping expense.

Therefore, this project does not claim to calculate net profit or fully loaded contribution margin.

---

# 7. Key Findings

## Finding 1 — Overall Return Exposure

The return analysis identified:

| Metric | Result |
|---|---:|
| Return events | 2,433 |
| Orders with returns | 2,223 |
| Returned order items | 2,433 |
| Total returned units | 2,882 |
| Total refunds | $410,427.05 |

The dataset contains more return events than orders with returns, meaning some orders experienced multiple return events.

The average quantity returned per event was approximately 1.18 units.

### Unit return rate

| Metric | Result |
|---|---:|
| Delivered orders | 12,030 |
| Delivered order items | 25,509 |
| Delivered units sold | 35,994 |
| Returned units | 2,882 |
| Unit return rate | **8.01%** |

Using all sold units, including units from non-delivered orders, would produce an inappropriate denominator for this return-rate calculation.

**Business interpretation:** Approximately 8 out of every 100 delivered units were returned in the dataset.

---

## Finding 2 — Return Reasons Reveal Improvement Opportunities

The overall return reasons were:

| Return reason | Returned units | Share of returned units |
|---|---:|---:|
| Wrong size or fit | 838 | 29.08% |
| Not as described | 573 | 19.88% |
| Changed mind | 499 | 17.31% |
| Damaged on arrival | 372 | 12.91% |
| Quality below expectation | 361 | 12.53% |
| Late delivery | 239 | 8.29% |

Wrong size or fit is the largest return reason.

Combining wrong size or fit, not as described, and quality below expectation gives 1,772 returned units, representing approximately 61.49% of all returned units.

**Business interpretation:** A significant proportion of returns is associated with product expectations, sizing and perceived quality. This suggests opportunities to investigate product information, sizing guidance and quality consistency.

These are observed return reasons, not proven root causes.

---

## Finding 3 — Apparel Has the Highest Return Pressure

Category-level results:

| Category | Units sold | Returned units | Return rate | Refunds |
|---|---:|---:|---:|---:|
| Apparel | 9,353 | 1,435 | **15.34%** | $142,470.53 |
| Sports | 4,780 | 410 | 8.58% | $87,195.93 |
| Home & Kitchen | 4,727 | 257 | 5.44% | $30,936.77 |
| Toys & Games | 4,653 | 250 | 5.37% | $15,001.70 |
| Beauty | 4,720 | 218 | 4.62% | $14,046.77 |
| Electronics | 7,761 | 312 | **4.02%** | $120,775.35 |

Apparel has the highest return rate and refund amount.

Electronics has a relatively low return rate but the second-highest refund amount, demonstrating why refund totals and return rates must be interpreted together.

### Apparel subcategory analysis

| Subcategory | Return rate |
|---|---:|
| Footwear | 15.90% |
| T-Shirts | 15.15% |
| Dresses | 15.13% |
| Jackets | 15.11% |

All four Apparel subcategories show elevated and relatively similar return rates.

This suggests that the issue may extend beyond a small number of individual products.

---

## Finding 4 — A Small Group of Apparel Products Has Particularly High Return Rates

The product-level analysis applied a minimum threshold of 30 units sold to avoid highlighting products with very small sales volumes.

Examples of high-return products:

| Product | Units sold | Returned units | Return rate |
|---|---:|---:|---:|
| Marlowe Dresse 0062 | 107 | 30 | **28.04%** |
| Solstice Footwear 0028 | 105 | 26 | 24.76% |
| Corvid T-Shirt 0015 | 112 | 26 | 23.21% |
| Tanuki T-Shirt 0068 | 104 | 24 | 23.08% |
| Vantia Footwear 0008 | 87 | 20 | 22.99% |

All 15 products in the highest-return-rate shortlist belonged to Apparel.

The reason analysis showed that:

- Wrong size or fit was the leading reason for four of the five products examined.
- Tanuki T-Shirt 0068 had changed mind as its leading reason.
- Solstice Footwear 0028 had a notable quality-below-expectation component.
- Marlowe Dresse 0062 had substantial wrong-size and changed-mind returns.

**Business interpretation:** These products are candidates for further investigation. Their return patterns suggest that product-specific sizing, descriptions and customer expectations may need attention.

A high return rate does not automatically prove that a product is unprofitable.

---

## Finding 5 — Return Patterns Differ Across Countries

| Country | Unit return rate | Refunds |
|---|---:|---:|
| UAE | **9.05%** | $34,802.23 |
| Germany | 8.72% | $43,967.89 |
| Canada | 8.30% | $26,179.00 |
| Saudi Arabia | 8.25% | $28,009.50 |
| France | 8.24% | $29,036.13 |
| Brazil | 8.19% | $27,011.25 |
| Spain | 8.11% | $18,531.84 |
| UK | 8.10% | $41,931.87 |
| Japan | 7.70% | $19,138.53 |
| USA | 7.64% | $86,432.81 |
| Australia | 7.39% | $21,517.58 |
| India | **7.18%** | $33,868.42 |

The UAE has the highest observed return rate, while India has the lowest.

The USA has the highest total refunds, largely in the context of its larger sales volume.

Country-specific reason analysis revealed some differences:

- Wrong size or fit was a leading reason in most markets.
- In Saudi Arabia, not as described was the leading reason.
- In Japan, quality below expectation was the leading reason.

**Business interpretation:** Market-level differences should be investigated alongside product mix, customer expectations and return reasons. The data does not establish that geography itself causes returns.

---

## Finding 6 — Returned Inventory Is Not Always Lost Inventory

The return analysis examined item condition and whether returned products were marked as restocked.

| Restocked? | Returned units | Original product cost |
|---|---:|---:|
| Yes | 1,807 | $152,247.43 |
| No | 1,075 | $95,124.36 |
| **Total** | **2,882** | **$247,371.79** |

Approximately 62.7% of returned units were marked as restocked.

However, restocking and item condition are separate fields:

- Some damaged products were marked as restocked.
- Some resellable products were not marked as restocked.

Restocked inventory does not automatically mean that the product was resold or that the business recovered its original cost in cash.

**Business interpretation:** Inventory recovery should be measured separately from refunds. The restocking process and condition classifications deserve operational validation.

---

## Finding 7 — Financial Impact of Returns

Delivered merchandise economics:

| Metric | USD |
|---|---:|
| Net merchandise revenue | $6,109,150.81 |
| Product cost | $4,029,094.05 |
| Recorded gross profit | $2,080,056.63 |

The difference of approximately $0.13 between revenue minus cost and recorded gross profit is a small reconciliation discrepancy.

Return-related measures:

| Metric | USD |
|---|---:|
| Refunds | $410,427.05 |
| Original cost of returned units | $247,371.79 |
| Original cost of restocked units | $152,247.43 |
| Original cost of non-restocked units | $95,124.36 |

Two illustrative gross profit proxy scenarios were calculated.

**Conservative scenario**

`$2,080,056.63 − $410,427.05 = $1,669,629.58`

This subtracts recorded refunds without assuming inventory recovery.

**Inventory recovery scenario**

`$2,080,056.63 − $410,427.05 + $152,247.43 = $1,821,877.01`

This assumes that the original cost of restocked products is fully recoverable.

The second scenario is an optimistic inventory-recovery assumption, not realized revenue or cash.

Neither figure is audited profit. Actual operating and reverse-logistics costs are not available in the dataset.

---

## Finding 8 — Apparel Has the Highest Gross Profit Proxy Erosion

| Category | Pre-return gross profit | Refunds | Inventory recovery | Erosion | Adjusted gross profit proxy |
|---|---:|---:|---:|---:|---:|
| Apparel | $480,329.10 | $142,470.53 | $42,971.81 | **20.71%** | $380,830.38 |
| Sports | $385,651.58 | $87,195.93 | $33,136.19 | 14.02% | $331,591.84 |
| Electronics | $686,160.62 | $120,775.35 | $56,465.94 | 9.37% | $621,851.21 |
| Home & Kitchen | $217,697.86 | $30,936.77 | $11,284.96 | 9.03% | $198,046.05 |
| Toys & Games | $125,349.52 | $15,001.70 | $5,210.66 | 7.81% | $115,558.48 |
| Beauty | $184,867.95 | $14,046.77 | $3,177.87 | 5.88% | $173,999.05 |

Apparel has the highest gross profit proxy erosion at 20.71%.

Sports is the second-highest at 14.02%.

Electronics has the largest adjusted gross profit proxy despite its substantial refund amount.

**Business interpretation:** Apparel should be the first category investigated for return-reduction opportunities. Electronics should remain under financial monitoring, but its current return-rate and erosion profile is less concerning than Apparel's.

---

## Finding 9 — Repeat Customers Generate More Business and More Return Exposure

Customer segmentation was based on the number of delivered orders:

- One-time customer: one delivered order.
- Repeat customer: more than one delivered order.

| Metric | One-time | Repeat |
|---|---:|---:|
| Customers | 205 | 2,745 |
| Delivered orders | 205 | 11,825 |
| Average delivered orders per customer | 1.00 | 4.31 |
| Average delivered order value per customer | $579.06 | $2,449.41 |
| Customers with returns | 34 | 1,575 |
| Customer return incidence | 16.59% | 57.38% |
| Units sold | 630 | 35,364 |
| Returned units | 44 | 2,838 |
| Unit return rate | 6.98% | 8.03% |
| Refunds | $5,967.32 | $404,459.73 |
| Average refund per customer | $29.11 | $147.34 |
| Average returned units per customer | 0.21 | 1.03 |
| Average refund per customer who returned | $175.51 | $256.80 |

Repeat customers account for the majority of purchasing activity and refunds.

Their unit return rate is 8.03%, compared with 6.98% for one-time customers.

This difference is observational and does not establish that repeat customers are inherently more likely to return products.

**Business interpretation:** The company should not discourage repeat customers simply because they generate more refunds. Their purchasing volume is also substantially higher. Return-reduction initiatives should focus on product and experience issues rather than penalizing valuable customer segments.

---

# 8. Business Recommendation

## Priority 1: Investigate Apparel

Apparel should be the first category investigated because it has:

- The highest return rate: 15.34%.
- The highest refund amount: $142,470.53.
- The highest gross profit proxy erosion: 20.71%.
- Multiple products with return rates above 20%.

## Priority 2: Improve Sizing and Product Information

Within Apparel:

| Return reason | Returned units | Refunds |
|---|---:|---:|
| Wrong size or fit | 394 | $39,421.80 |
| Not as described | 319 | $30,925.00 |

Together, these reasons account for 713 returned units and $70,346.80 in refunds.

Possible initiatives:

- Introduce more detailed size charts and garment measurements.
- Improve fit guidance and product recommendations.
- Review product descriptions and images for accuracy.
- Investigate sizing consistency for high-return products.
- Review customer feedback for recurring product-specific issues.

## Priority 3: Investigate Sports

Sports has the second-highest category return rate and gross profit proxy erosion.

Specific product-level analysis can help identify which products contribute most to this pressure.

## Priority 4: Monitor Electronics Refund Exposure

Electronics has a relatively low return rate but substantial refund dollars.

Management should monitor high-value returned products and investigate whether particular product types account for disproportionate refund exposure.

## Priority 5: Improve Return and Inventory Reporting

The difference between restocking status and item condition indicates that return-processing classifications should be reviewed.

Management should track:

- Returned units.
- Refund amount.
- Item condition.
- Restocking status.
- Actual resale or inventory recovery value.

---

# 9. Scenario Analysis — Reducing Apparel Wrong-Size Returns

A targeted intervention scenario was modelled:

> What would happen if the business reduced Apparel returns caused by wrong size or fit by 15%?

The calculation uses the observed Apparel wrong-size refund exposure.

| Metric | Result |
|---|---:|
| Current wrong-size returned units | 394 |
| Current wrong-size refunds | $39,421.80 |
| Assumed return reduction | 15% |
| Estimated prevented units | 59.10 |
| Estimated avoided refunds | **$5,913.27** |
| Remaining refund exposure | $33,508.53 |

Calculation:

`Estimated Avoided Refunds = $39,421.80 × 15%`

`Estimated Avoided Refunds = $5,913.27`

This is a scenario estimate, not a forecast or guaranteed saving.

### Scenario assumptions

- Wrong-size Apparel returns decrease by 15%.
- Prevented returns have the same average refund value as existing wrong-size returns.
- Other return reasons remain unchanged.
- Intervention costs are excluded.
- The estimate does not include changes in customer behaviour or other operating costs.

**Business interpretation:** Improving size guidance is a reasonable intervention to test because wrong size or fit is the largest Apparel return reason. A pilot could measure the actual change in return rates and refund exposure before wider implementation.

---

# 10. Limitations and Assumptions

Transparency about limitations is essential to interpreting the findings correctly.

1. **Synthetic data:** All findings are based on simulated data, not a real company's transactions.
2. **No actual shipping expense:** Shipping fees are customer charges, not the company's shipping cost.
3. **No reverse-logistics expense:** Return shipping, inspection, warehouse handling and processing costs are unavailable.
4. **No payment-processing expense:** These costs cannot be included in gross profit calculations.
5. **Inventory recovery assumption:** Restocked units are assigned their original product cost in the recovery scenario. This does not prove that their full cost was recovered through resale.
6. **Refunds versus returns:** Refund amounts and returned physical units are different measures and must be analysed separately.
7. **No causal proof:** Return reasons identify reported associations, not confirmed root causes.
8. **Customer segmentation:** One-time and repeat segments are based on delivered order counts in the available dataset.
9. **Scenario analysis:** The 15% intervention is an explicit assumption used to estimate potential impact, not an observed improvement.

For these reasons, the project uses terms such as **gross profit proxy**, **refund exposure** and **estimated avoided refunds**, rather than claiming to calculate audited net profit or guaranteed savings.

---

# 11. SQL Skills Demonstrated

This project demonstrates practical PostgreSQL skills, including:

- Relational database design and table relationships.
- Primary keys, foreign keys and indexes.
- Data type conversion and staging-table creation.
- Data profiling and data-quality validation.
- Financial reconciliation.
- Multi-table joins.
- Common Table Expressions (CTEs).
- Aggregations and conditional aggregation.
- `CASE` expressions.
- `FILTER` clauses.
- `COALESCE` and `NULLIF`.
- Customer segmentation.
- Product and category performance analysis.
- Return-rate and refund calculations.
- Avoiding join fanout through pre-aggregation.
- Scenario modelling and business interpretation.

---

# 12. Repository Structure

```text
The-Hidden-Cost-of-Free-Returns/
├── data/
│   ├── README.md
│   └── *.csv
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
├── documentation/
│   └── project-report.md
├── .gitignore
└── README.md
```

The SQL scripts are intended to be run in numeric order after importing the CSV
files into the `raw` tables.

---

# 13. Final Conclusion

The analysis shows that sales volume and refund amounts alone do not provide a complete picture of e-commerce performance.

Apparel is the clearest priority for management investigation. It has the highest unit return rate, refund amount and gross profit proxy erosion. Its return patterns also reveal actionable areas, particularly sizing and product information.

Electronics presents a different situation: it has substantial refunds but a much lower return rate and gross profit proxy erosion.

Repeat customers generate most of the business's sales activity and refunds, so they should not be treated as undesirable customers. Instead, return-prevention efforts should focus on the underlying product and customer-experience issues.

The scenario analysis estimates that a 15% reduction in Apparel wrong-size returns could avoid approximately $5,913.27 in refunds, subject to the stated assumptions.

**The central business lesson is that successful e-commerce analysis must look beyond revenue and refund totals. It must connect sales, product costs, returns, inventory recovery and customer behaviour to identify where the business can make better decisions.**
