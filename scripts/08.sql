---------------------------------------------------------------------------------
----Are expensive products causing disproportionate refund losses?
---------------------------------------------------------------------------------

SELECT
    COUNT(*) AS total_order_item_rows,
    ROUND(SUM(line_total_usd), 2) AS net_merchandise_revenue_usd,
    ROUND(SUM(quantity * unit_cost_usd), 2) AS total_product_cost_usd,
    ROUND(SUM(line_profit_usd), 2) AS recorded_gross_profit_usd
FROM staging.order_items oi
JOIN staging.orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'Delivered';

---------------------------------------------------------------------------------
--- understanding condition of returned products 
---------------------------------------------------------------------------------

SELECT 
	restocked,
	item_condition,
	COUNT(*) AS retuen_events,
	SUM(quantity_returned) as units_returned,
	ROUND(SUM(refund_amount_usd),2) as refunds_usd
FROM staging.returns
GROUP BY 
	restocked,
	item_condition ;

--------------------------------------------------------------------------------
--which return reasons are associated with products not being restocked.
--------------------------------------------------------------------------------

SELECT 
	return_reason,
	COUNT(*) AS return_events,
	SUM(quantity_returned) as units_returned,

	SUM(quantity_returned) FILTER(WHERE restocked= true) as restocked_units,

	SUM(quantity_returned) FILTER(WHERE restocked= false)as not_restocked_units,

	ROUND(
		100.0 * SUM(quantity_returned) FILTER(WHERE restocked = false)
		/ SUM(quantity_returned),
		2
	) as not_restocked_pct
FROM staging.returns
GROUP BY return_reason
ORDER BY not_restocked_pct DESC ;

---------------------------------------------------------------------------
WITH return_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refund_usd
    FROM staging.returns
    GROUP BY order_item_id
)

SELECT
    ROUND(
        SUM(rs.refund_usd), 2
    ) AS total_refunds_usd,

    ROUND(
        SUM(rs.returned_units * oi.unit_cost_usd), 2
    ) AS estimated_cost_of_returned_units_usd,

    ROUND(
        SUM(oi.quantity * oi.unit_cost_usd), 2
    ) AS total_delivered_product_cost_usd,

    ROUND(
        SUM(rs.returned_units)::NUMERIC
        / SUM(oi.quantity) * 100, 2
    ) AS returned_unit_rate_pct

FROM return_summary rs
JOIN staging.order_items oi
    ON rs.order_item_id = oi.order_item_id
JOIN staging.orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'Delivered';

WITH return_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refund_usd
    FROM staging.returns
    GROUP BY order_item_id
),

delivered_items AS (
    SELECT
        oi.order_item_id,
        oi.quantity,
        oi.unit_cost_usd,
        COALESCE(rs.returned_units, 0) AS returned_units,
        COALESCE(rs.refund_usd, 0) AS refund_usd
    FROM staging.order_items oi
    JOIN staging.orders o
        ON oi.order_id = o.order_id
    LEFT JOIN return_summary rs
        ON oi.order_item_id = rs.order_item_id
    WHERE o.order_status = 'Delivered'
)

SELECT
    COUNT(*) AS delivered_item_rows,
    SUM(quantity) AS delivered_units,
    SUM(returned_units) AS returned_units,

    ROUND(
        100.0 * SUM(returned_units) / SUM(quantity), 2
    ) AS returned_unit_rate_pct,

    ROUND(
        SUM(quantity * unit_cost_usd), 2
    ) AS delivered_product_cost_usd,

    ROUND(
        SUM(returned_units * unit_cost_usd), 2
    ) AS returned_product_cost_usd,

    ROUND(SUM(refund_usd), 2) AS refunds_usd

FROM delivered_items;