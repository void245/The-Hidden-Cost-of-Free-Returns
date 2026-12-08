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
---------------------------------------------------------------------------------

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
---------------------------------------------------------------------------------------
-- calculating inventory cost by restocking status 
---------------------------------------------------------------------------------------

WITH return_summary AS(
	SELECT 
		order_item_id,
		SUM(quantity_returned)as returned_units,
		SUM(refund_amount_usd) as refund_usd
	FROM staging.returns
	GROUP BY order_item_id
),
returned_inventory as (
	SELECT 
		r.order_item_id,
		r.restocked,
		SUM(r.quantity_returned)as returned_units
	FROM staging.returns r
	GROUP BY r.order_item_id, r.restocked 
)

SELECT
    ri.restocked,

    SUM(ri.returned_units) AS returned_units,

    ROUND(
        SUM(ri.returned_units * oi.unit_cost_usd), 2
    ) AS original_product_cost_usd,

    ROUND(
        SUM(ri.returned_units * oi.unit_cost_usd)
        / SUM(ri.returned_units), 2
    ) AS avg_cost_per_returned_unit

FROM returned_inventory ri
JOIN staging.order_items oi
    ON ri.order_item_id = oi.order_item_id
JOIN staging.orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'Delivered'
GROUP BY ri.restocked
ORDER BY ri.restocked DESC;

--------------------------------------------------------------------------------------
-- Which products lose the most value after returns?
--------------------------------------------------------------------------------------

WITH return_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refund_usd
    FROM staging.returns
    GROUP BY order_item_id
),

recovery_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS restocked_units
    FROM staging.returns
    WHERE restocked = true
    GROUP BY order_item_id
),

product_performance AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        p.subcategory,

        SUM(oi.quantity) AS units_sold,

        SUM(COALESCE(rs.returned_units, 0))
            AS returned_units,

        SUM(oi.line_profit_usd)
            AS pre_return_gross_profit_usd,

        SUM(COALESCE(rs.refund_usd, 0))
            AS refunds_usd,

        SUM(
            COALESCE(recs.restocked_units, 0)
            * oi.unit_cost_usd
        ) AS inventory_recovery_usd

    FROM staging.order_items oi

    JOIN staging.orders o
        ON oi.order_id = o.order_id

    JOIN staging.products p
        ON oi.product_id = p.product_id

    LEFT JOIN return_summary rs
        ON oi.order_item_id = rs.order_item_id

    LEFT JOIN recovery_summary recs
        ON oi.order_item_id = recs.order_item_id

    WHERE o.order_status = 'Delivered'

    GROUP BY
        p.product_id,
        p.product_name,
        p.category,
        p.subcategory
)

SELECT
    product_id,
    product_name,
    category,
    subcategory,

    units_sold,
    returned_units,

    ROUND(
        100.0 * returned_units / NULLIF(units_sold, 0),
        2
    ) AS return_rate_pct,

    ROUND(pre_return_gross_profit_usd, 2)
        AS pre_return_gross_profit_usd,

    ROUND(refunds_usd, 2)
        AS refunds_usd,

    ROUND(inventory_recovery_usd, 2)
        AS inventory_recovery_usd,

    ROUND(
        pre_return_gross_profit_usd
        - refunds_usd
        + inventory_recovery_usd,
        2
    ) AS adjusted_gp_proxy_usd

FROM product_performance

WHERE units_sold >= 30

ORDER BY adjusted_gp_proxy_usd ASC

LIMIT 15;
-------------------------------------------------------------------------
--Which products lose the highest percentage of their gross profit?
-------------------------------------------------------------------------
WITH return_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refund_usd
    FROM staging.returns
    GROUP BY order_item_id
),

recovery_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS restocked_units
    FROM staging.returns
    WHERE restocked = true
    GROUP BY order_item_id
),

product_performance AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        p.subcategory,

        SUM(oi.quantity) AS units_sold,

        SUM(COALESCE(rs.returned_units, 0))
            AS returned_units,

        SUM(oi.line_profit_usd)
            AS pre_return_gross_profit_usd,

        SUM(COALESCE(rs.refund_usd, 0))
            AS refunds_usd,

        SUM(
            COALESCE(recs.restocked_units, 0)
            * oi.unit_cost_usd
        ) AS inventory_recovery_usd

    FROM staging.order_items oi

    JOIN staging.orders o
        ON oi.order_id = o.order_id

    JOIN staging.products p
        ON oi.product_id = p.product_id

    LEFT JOIN return_summary rs
        ON oi.order_item_id = rs.order_item_id

    LEFT JOIN recovery_summary recs
        ON oi.order_item_id = recs.order_item_id

    WHERE o.order_status = 'Delivered'

    GROUP BY
        p.product_id,
        p.product_name,
        p.category,
        p.subcategory
)
SELECT
    product_id,
    product_name,
    category,
    subcategory,
    units_sold,
    returned_units,

    ROUND(
        100.0 * returned_units / NULLIF(units_sold, 0),
        2
    ) AS return_rate_pct,

    ROUND(pre_return_gross_profit_usd, 2)
        AS pre_return_gp_usd,

    ROUND(refunds_usd, 2)
        AS refunds_usd,

    ROUND(inventory_recovery_usd, 2)
        AS inventory_recovery_usd,

    ROUND(
        100.0 * (refunds_usd - inventory_recovery_usd)
        / NULLIF(pre_return_gross_profit_usd, 0),
        2
    ) AS gross_profit_erosion_pct,

    ROUND(
        pre_return_gross_profit_usd
        - refunds_usd
        + inventory_recovery_usd,
        2
    ) AS adjusted_gp_proxy_usd

FROM product_performance

WHERE units_sold >= 30
  AND pre_return_gross_profit_usd > 0

ORDER BY gross_profit_erosion_pct DESC

LIMIT 15;
;