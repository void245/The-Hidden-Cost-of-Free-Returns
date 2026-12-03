create schema raw ;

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

-- data is imported using import/export function of pgadmin

-- VERIFY THE IMPORTED DATA 
SELECT 'customers' AS table_name, COUNT(*) AS total_rows
FROM raw.customers

UNION ALL

SELECT 'products', COUNT(*)
FROM raw.products

UNION ALL

SELECT 'orders', COUNT(*)
FROM raw.orders

UNION ALL

SELECT 'order_items', COUNT(*)
FROM raw.order_items

UNION ALL

SELECT 'returns', COUNT(*)
FROM raw.returns;

---INSPECT AF FEW RECORDS 
select * from raw.orders   ;

select * from raw.returns ;

---- checking for duplicate primary key ----

SELECT 
	customer_id ,
	COUNT(*) AS occurances
FROM raw.customers 
GROUP BY customer_id 
HAVING COUNT(*) > 1 ;

SELECT 
	product_id ,
	COUNT(*) AS occurances 
FROM raw.products 
GROUP BY product_id 
HAVING COUNT(*) > 1 ;

SELECT order_id , COUNT(*) AS occurances 
FROM raw.orders
GROUP BY order_id 
HAVING COUNT(*) > 1 ;

SELECT order_item_id ,
count(*) as occurances
FROM raw.order_items
GROUP BY order_item_id 
HAVING COUNT(*) > 1 ;

SELECT return_id ,
COUNT(*) AS occurances
FROM raw.returns
GROUP BY return_id 
HAVING COUNT(*)> 1 ;


----------CHECKING MISSING CUSTOMER VALUE----------
SELECT 
	count(*) as total_rows ,
	COUNT(*) FILTER(
		WHERE customer_id is null or TRIM(customer_id) = ''
	) as missing_customer_id ,
	COUNT(*) FILTER (
		WHERE signup_date IS NULL OR TRIM(signup_date)=''
	) as missing_signup_date ,
	COUNT(*) FILTER(
		WHERE country IS NULL OR TRIM(country) = ''
	) as missing_country
FROM raw.customers ;


---------CHECKING REFERENTIAL INTEGRITY-----------
SELECT 
	o.order_id ,
	o.customer_id 
FROM raw.orders o
LEFT JOIN raw.customers c
ON o.customer_id = c.customer_id 
WHERE c.customer_id IS NULL ;

---------------------------------------------------

SELECT oi.order_item_id ,
	   oi.order_id 
FROM raw.order_items oi
LEFT JOIN raw.orders o
ON oi.order_id = o.order_id 
WHERE o.order_id IS NULL ;

-----------------------------------------------------
SELECT
    oi.order_item_id,
    oi.product_id
FROM raw.order_items oi
LEFT JOIN raw.products p
    ON oi.product_id = p.product_id
WHERE p.product_id IS NULL; 

------------------------------------------------
SELECT
    r.return_id,
    r.order_id AS return_order_id,
    oi.order_id AS actual_order_id,
    r.product_id AS return_product_id,
    oi.product_id AS actual_product_id
FROM raw.returns r
JOIN raw.order_items oi
    ON r.order_item_id = oi.order_item_id
WHERE
    r.order_id <> oi.order_id
    OR r.product_id <> oi.product_id;

	