CREATE SCHEMA raw;

SELECT schema_name
FROM information_schema.schemata
WHERE schema_name = 'raw';

 CREATE TABLE raw.customers (
    customer_id TEXT,
    customer_name TEXT,
    country TEXT,
    region TEXT,
    currency_code TEXT,
    signup_date TEXT,
    acquisition_channel TEXT,
    preferred_device TEXT,
    newsletter_opt_in TEXT,
    first_order_date TEXT,
    lifetime_orders TEXT,
    lifetime_spend_usd TEXT
);

CREATE TABLE raw.products (
	product_id text ,
	product_name text ,
	category text ,
	subcategory text ,
	brand text ,
	list_price_usd text ,
	unit_cost_usd text ,
	weight_kg text ,
	launch_date text ,
	is_active text 
);

CREATE TABLE raw.orders (
    order_id TEXT,
    customer_id TEXT,
    order_date TEXT,
    order_month TEXT,
    sales_channel TEXT,
    device_type TEXT,
    payment_method TEXT,
    shipping_country TEXT,
    shipping_region TEXT,
    currency_code TEXT,
    fx_rate_to_usd TEXT,
    items_count TEXT,
    gross_amount_local TEXT,
    discount_local TEXT,
    shipping_fee_local TEXT,
    tax_local TEXT,
    order_total_local TEXT,
    order_total_usd TEXT,
    order_status TEXT,
    delivery_days TEXT
);

CREATE TABLE raw.order_items (
    order_item_id TEXT,
    order_id TEXT,
    product_id TEXT,
    quantity TEXT,
    unit_price_local TEXT,
    line_discount_local TEXT,
    line_total_local TEXT,
    line_total_usd TEXT,
    unit_cost_usd TEXT,
    line_profit_usd TEXT,
    currency_code TEXT
);

CREATE TABLE raw.returns (
    return_id TEXT,
    order_id TEXT,
    order_item_id TEXT,
    product_id TEXT,
    customer_id TEXT,
    return_date TEXT,
    return_month TEXT,
    days_to_return TEXT,
    quantity_returned TEXT,
    return_reason TEXT,
    item_condition TEXT,
    refund_amount_local TEXT,
    refund_amount_usd TEXT,
    restocked TEXT,
    currency_code TEXT
);

-- verifing table creations 
SELECT table_name 
FROM information_schema.tables 
where table_schema = 'raw'
order by table_name ;

-- Import the CSV files into their matching raw tables with pgAdmin.
-- Run 02_data_profiling.sql after the import is complete.