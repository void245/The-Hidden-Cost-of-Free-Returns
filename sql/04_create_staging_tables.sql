CREATE SCHEMA IF NOT EXISTS staging;

SELECT * FROM raw.returns;
-------------------------------------------------------------
------------- STAGING FOR CUSTOMERS -------------------------
-------------------------------------------------------------
CREATE TABLE staging.customers AS
SELECT
    TRIM(customer_id) AS customer_id,
    TRIM(customer_name) AS customer_name,
    TRIM(country) AS country,
    TRIM(region) AS region,
    TRIM(currency_code) AS currency_code,

    TO_DATE(
        NULLIF(TRIM(signup_date), ''),
        'DD-MM-YYYY'
    ) AS signup_date,

    TRIM(acquisition_channel) AS acquisition_channel,
    TRIM(preferred_device) AS preferred_device,

    CASE
        WHEN LOWER(TRIM(newsletter_opt_in)) = 'yes'
            THEN TRUE
        WHEN LOWER(TRIM(newsletter_opt_in)) = 'no'
            THEN FALSE
        ELSE NULL
    END AS newsletter_opt_in,

    TO_DATE(
        NULLIF(TRIM(first_order_date), ''),
        'DD-MM-YYYY'
    ) AS first_order_date,

    NULLIF(TRIM(lifetime_orders), '')::INTEGER
        AS lifetime_orders,

    NULLIF(TRIM(lifetime_spend_usd), '')::NUMERIC(14,2)
        AS lifetime_spend_usd

FROM raw.customers;
-----------------------------------------------------------
-------------------- FOR TABLE PRODUCTS -------------------
-----------------------------------------------------------
CREATE TABLE staging.products as 
	SELECT 
		TRIM(product_id ) as product_id ,
		TRIM(product_name) as product_name,
		TRIM(category) as category ,
		TRIM(subcategory) as subcategory,
		TRIM(brand) as brand ,
		NULLIF(TRIM(list_price_usd),''):: NUMERIC(14,2) AS list_price_usd,
		NULLIF(TRIM(unit_cost_usd),''):: NUMERIC(14,2) as unit_cost_usd,
		NULLIF(TRIM(weight_kg),''):: NUMERIC(10,3) AS weight_kg,
		TO_DATE(
			NULLIF(TRIM(launch_date),''),
			'DD-MM-YYYY'
		)AS launch_date,

		CASE 
			WHEN LOWER(TRIM(is_active)) = 'yes' THEN TRUE
			WHEN LOWER(TRIM(is_active)) = 'no' THEN FALSE
			ELSE NULL
		END AS is_active
    from raw.products ;
--- verify--
SELECT
    COUNT(*) AS total_products,
    COUNT(DISTINCT product_id) AS unique_products
FROM staging.products;

-----------------------------------------------------------

CREATE TABLE staging.orders AS
SELECT
    TRIM(order_id) AS order_id,
    TRIM(customer_id) AS customer_id,

    TO_DATE(
        NULLIF(TRIM(order_date), ''),
        'DD-MM-YYYY'
    ) AS order_date,

    TO_DATE(
        NULLIF(TRIM(order_month), '') || '-01',
        'YYYY-MM-DD'
    ) AS order_month,

    TRIM(sales_channel) AS sales_channel,
    TRIM(device_type) AS device_type,
    TRIM(payment_method) AS payment_method,
    TRIM(shipping_country) AS shipping_country,
    TRIM(shipping_region) AS shipping_region,
    TRIM(currency_code) AS currency_code,

    NULLIF(TRIM(fx_rate_to_usd), '')::NUMERIC(14,6)
        AS fx_rate_to_usd,

    NULLIF(TRIM(items_count), '')::INTEGER
        AS items_count,

    NULLIF(TRIM(gross_amount_local), '')::NUMERIC(14,2)
        AS gross_amount_local,

    NULLIF(TRIM(discount_local), '')::NUMERIC(14,2)
        AS discount_local,

    NULLIF(TRIM(shipping_fee_local), '')::NUMERIC(14,2)
        AS shipping_fee_local,

    NULLIF(TRIM(tax_local), '')::NUMERIC(14,2)
        AS tax_local,

    NULLIF(TRIM(order_total_local), '')::NUMERIC(14,2)
        AS order_total_local,

    NULLIF(TRIM(order_total_usd), '')::NUMERIC(14,2)
        AS order_total_usd,

    TRIM(order_status) AS order_status,

    NULLIF(TRIM(delivery_days), '')::INTEGER
        AS delivery_days

FROM raw.orders;

-- verify--
SELECT
    COUNT(*) AS total_orders,
    COUNT(DISTINCT order_id) AS unique_orders,
    MIN(order_date) AS first_order_date,
    MAX(order_date) AS last_order_date
FROM staging.orders;

-----------------------------------------------------------

CREATE TABLE staging.order_items AS
SELECT
    TRIM(order_item_id) AS order_item_id,
    TRIM(order_id) AS order_id,
    TRIM(product_id) AS product_id,

    NULLIF(TRIM(quantity), '')::INTEGER AS quantity,

    NULLIF(TRIM(unit_price_local), '')::NUMERIC(14,2)
        AS unit_price_local,

    NULLIF(TRIM(line_discount_local), '')::NUMERIC(14,2)
        AS line_discount_local,

    NULLIF(TRIM(line_total_local), '')::NUMERIC(14,2)
        AS line_total_local,

    NULLIF(TRIM(line_total_usd), '')::NUMERIC(14,2)
        AS line_total_usd,

    NULLIF(TRIM(unit_cost_usd), '')::NUMERIC(14,2)
        AS unit_cost_usd,

    NULLIF(TRIM(line_profit_usd), '')::NUMERIC(14,2)
        AS line_profit_usd,

    TRIM(currency_code) AS currency_code

FROM raw.order_items;
-- verufy --
SELECT
    COUNT(*) AS total_items,
    COUNT(DISTINCT order_item_id) AS unique_items,
    SUM(quantity) AS total_units_sold,
    SUM(line_total_usd) AS total_item_value_usd
FROM staging.order_items;
--------------------------------------------------------------

CREATE TABLE staging.returns AS
SELECT
    TRIM(return_id) AS return_id,
    TRIM(order_id) AS order_id,
    TRIM(order_item_id) AS order_item_id,
    TRIM(product_id) AS product_id,
    TRIM(customer_id) AS customer_id,

    TO_DATE(
        NULLIF(TRIM(return_date), ''),
        'DD-MM-YYYY'
    ) AS return_date,

    TO_DATE(
        NULLIF(TRIM(return_month), '') || '-01',
        'YYYY-MM-DD'
    ) AS return_month,

    NULLIF(TRIM(days_to_return), '')::INTEGER
        AS days_to_return,

    NULLIF(TRIM(quantity_returned), '')::INTEGER
        AS quantity_returned,

    TRIM(return_reason) AS return_reason,
    TRIM(item_condition) AS item_condition,

    NULLIF(TRIM(refund_amount_local), '')::NUMERIC(14,2)
        AS refund_amount_local,

    NULLIF(TRIM(refund_amount_usd), '')::NUMERIC(14,2)
        AS refund_amount_usd,

    CASE
        WHEN LOWER(TRIM(restocked)) = 'yes' THEN TRUE
        WHEN LOWER(TRIM(restocked)) = 'no' THEN FALSE
        ELSE NULL
    END AS restocked,

    TRIM(currency_code) AS currency_code

FROM raw.returns;

--- verify---
SELECT
    COUNT(*) AS total_return_events,
    COUNT(DISTINCT return_id) AS unique_return_events,
    SUM(quantity_returned) AS total_units_returned,
    SUM(refund_amount_usd) AS total_refunds_usd
FROM staging.returns;

-------------------------final verification---------------------
SELECT 'customers' AS table_name,
       (SELECT COUNT(*) FROM raw.customers) AS raw_rows,
       (SELECT COUNT(*) FROM staging.customers) AS staging_rows

UNION ALL

SELECT 'products',
       (SELECT COUNT(*) FROM raw.products),
       (SELECT COUNT(*) FROM staging.products)

UNION ALL
SELECT 'orders',
       (SELECT COUNT(*) FROM raw.orders),
       (SELECT COUNT(*) FROM staging.orders)

UNION ALL

SELECT 'order_items',
       (SELECT COUNT(*) FROM raw.order_items),
       (SELECT COUNT(*) FROM staging.order_items)

UNION ALL

SELECT 'returns',
       (SELECT COUNT(*) FROM raw.returns),
       (SELECT COUNT(*) FROM staging.returns);


