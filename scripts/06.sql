---------------------------------------------------------
----------after review of financial result--------------
---------------------------------------------------------
-- Metric
-- Gross merchandise value before discounts (USD)	$7,580,254.35
-- Discounts (USD)	$493,856.27
-- Shipping charged (USD)	$25,840.72
-- Total order value (USD)	$477,228.65

---Based on the documented formula:
-- ORDER TOTAL = GROSS - DISCOUNT + SHIPPING + TAX

-- REPORTED FIG : 7580254.34-493856.27+25840.72 = 7112238.80

SELECT
    SUM(gross_amount_local / NULLIF(fx_rate_to_usd, 0))
        AS gross_usd,

    SUM(discount_local / NULLIF(fx_rate_to_usd, 0))
        AS discount_usd,

    SUM(shipping_fee_local / NULLIF(fx_rate_to_usd, 0))
        AS shipping_usd,

    SUM(tax_local / NULLIF(fx_rate_to_usd, 0))
        AS tax_usd,

    SUM(order_total_local / NULLIF(fx_rate_to_usd, 0))
        AS converted_order_total_usd,

    SUM(order_total_usd)
        AS stored_order_total_usd

FROM staging.orders;

--- inspect individual order 
SELECT
    order_id,
    currency_code,
    gross_amount_local,
    discount_local,
    shipping_fee_local,
    tax_local,
    order_total_local,
    fx_rate_to_usd,
    order_total_usd,
    order_total_local / NULLIF(fx_rate_to_usd, 0)
        AS calculated_order_usd
FROM staging.orders
ORDER BY order_id
LIMIT 10;

SELECT
    currency_code,
    MIN(fx_rate_to_usd) AS min_fx_rate,
    MAX(fx_rate_to_usd) AS max_fx_rate,
    AVG(fx_rate_to_usd) AS avg_fx_rate
FROM staging.orders
GROUP BY currency_code
ORDER BY currency_code;
------------------------------------------------------

---UNDERSTANDING FINANCIAL IMPACT OF RETURNS 

------------------------------------------------------

-- calculate overall returns 
SELECT 
	COUNT(*) AS total_return_events,
	COUNT(DISTINCT order_id) as orders_with_returns,
	COUNT(DISTINCT order_item_id) as returned_order_items,
	SUM(quantity_returned) as total_quantity_returned,
	SUM(refund_amount_usd) as total_refunds_usd
FROM staging.returns ;
---------------------------------------------------------

-- CALCULATE UNIT RETURN RATE 
-- Out of all units sold, what percentage of units were returned?
---------------------------------------------------------

-- UNIT RETURN RATE = (TOTAL QUANTITY RETURNED / TOTAL QUANTITY SOLD) * 100

SELECT
    COUNT(*) AS total_order_items,
    SUM(quantity) AS total_units_sold,
    COUNT(DISTINCT order_id) AS total_orders
FROM staging.order_items;

-----------------------------------------------------
-- calculating return rate only for delivered items 

SELECT
    COUNT(DISTINCT o.order_id) AS delivered_orders,
    COUNT(oi.order_item_id) AS delivered_order_items,
    SUM(oi.quantity) AS delivered_units_sold
FROM staging.orders o
JOIN staging.order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'Delivered';
	