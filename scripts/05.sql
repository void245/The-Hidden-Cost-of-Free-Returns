--------------------------------------------------------
----Financial Reconciliation and Data Quality Audit.----
--------------------------------------------------------


--------------	VALIDATING ORDER TOTAL -----------------

SELECT 
	order_id ,
	order_total_local,
	(
	gross_amount_local
	- discount_local
	+shipping_fee_local
	+tax_local
	) as calculated_total
FROM staging.orders
WHERE ABS(
order_total_local -
(
	gross_amount_local
	- discount_local
	+shipping_fee_local
	+tax_local
)
) > 0.02 ;

--------------VALIDATE ORDER TOTAL IN USD---------------

SELECT 
	order_id,
	order_total_local,
	fx_rate_to_usd,
	order_total_usd,
	order_total_local / NULLIF(fx_rate_to_usd,0) AS calculated_usd

FROM staging.orders
WHERE ABS(
	order_total_usd -
	(
	
		order_total_local / NULLIF(fx_rate_to_usd,0)
	)
) > 0.02 ;

------------validate order-item totals--------
SELECT
    order_item_id,
    quantity,
    unit_price_local,
    line_discount_local,
    line_total_local,

    (
        quantity * unit_price_local
        - line_discount_local
    ) AS calculated_line_total

FROM staging.order_items

WHERE ABS(
    line_total_local -
    (
        quantity * unit_price_local
        - line_discount_local
    )
) > 0.02;

------------------------------------------
---Reconcile order-level values with item-level values

WITH item_summary AS (
    SELECT
        order_id,

        SUM(line_total_local + line_discount_local)
            AS calculated_gross,

        SUM(line_discount_local)
            AS calculated_discount

    FROM staging.order_items
    GROUP BY order_id
)

SELECT
    o.order_id,
    o.gross_amount_local,
    i.calculated_gross,
    o.discount_local,
    i.calculated_discount

FROM staging.orders o

JOIN item_summary i
    ON o.order_id = i.order_id

WHERE
    ABS(o.gross_amount_local - i.calculated_gross) > 0.02

    OR

    ABS(o.discount_local - i.calculated_discount) > 0.02;
------------------------------------------------------------
-------------financial summary-------------------------

SELECT
    COUNT(*) AS total_orders,

    SUM(gross_amount_local) AS gross_amount_local,

    SUM(discount_local) AS total_discount_local,

    SUM(shipping_fee_local) AS shipping_charged_local,

    SUM(tax_local) AS total_tax_local,

    SUM(order_total_usd) AS total_order_value_usd

FROM staging.orders;

----------------------------------------------------------
---------CURRENCY NORMALIZATION AND ANALYTICAL PREPARATIONS---
------------------------------------------------------------

SELECT
    currency_code,
    COUNT(*) AS total_orders,
    SUM(discount_local) AS total_discount_local,
    SUM(shipping_fee_local) AS shipping_charged_local
FROM staging.orders
GROUP BY currency_code
ORDER BY currency_code;

---------------------------------------------------------
SELECT
    SUM(gross_amount_local / NULLIF(fx_rate_to_usd, 0))
        AS gross_amount_usd,

    SUM(discount_local / NULLIF(fx_rate_to_usd, 0))
        AS discount_usd,

    SUM(shipping_fee_local / NULLIF(fx_rate_to_usd, 0))
        AS shipping_charged_usd,

    SUM(order_total_usd)
        AS total_order_value_usd

FROM staging.orders;