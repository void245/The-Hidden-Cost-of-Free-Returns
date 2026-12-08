----------------------------------------------------------------------------
--Category-level financial performance
----------------------------------------------------------------------------

--Which product category loses the greatest proportion of its initial gross profit after refunds and estimated inventory recovery?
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
    category,

    SUM(units_sold) AS units_sold,

    SUM(returned_units) AS returned_units,

    ROUND(
        100.0 * SUM(returned_units)
        / NULLIF(SUM(units_sold), 0),
        2
    ) AS return_rate_pct,

    ROUND(
        SUM(pre_return_gross_profit_usd), 2
    ) AS pre_return_gp_usd,

    ROUND(
        SUM(refunds_usd), 2
    ) AS refunds_usd,

    ROUND(
        SUM(inventory_recovery_usd), 2
    ) AS inventory_recovery_usd,

    ROUND(
        100.0 * (
            SUM(refunds_usd)
            - SUM(inventory_recovery_usd)
        )
        / NULLIF(SUM(pre_return_gross_profit_usd), 0),
        2
    ) AS gross_profit_erosion_pct,

    ROUND(
        SUM(pre_return_gross_profit_usd)
        - SUM(refunds_usd)
        + SUM(inventory_recovery_usd),
        2
    ) AS adjusted_gp_proxy_usd

FROM product_performance

GROUP BY category

ORDER BY gross_profit_erosion_pct DESC;


------------------------------------------------------------
-- moving to customer behaviour 
------------------------------------------------------------

--Do repeat customers and one-time customers behave differently when it comes to returns?

with customer_orders as (
	select 
		customer_id,
		count(*)as delivered_orders,
		sum(order_total_usd) as delivered_order_value_usd
	from staging.orders
	where order_status = 'Delivered'
	group by customer_id
)

SELECT 
	CASE
		WHEN delivered_orders = 1 then 'One-time'
		else 'Repeat'
	end as customer_type ,

	count(*) as customers ,

	sum(delivered_orders) as delivered_orders,

	round(
		avg(delivered_orders),2
	)as avg_orders_per_customer,

	round(
		avg(delivered_order_value_usd),2
	)as avg_order_value_per_customer
FROM customer_orders
GROUP BY 
	CASE 
		WHEN delivered_orders = 1 then 'One-time'
		ELSE 'Repeat'
	END
order by customers desc ;

-----------------------------------------------------------------
-- COMAPARE RETURN BEHAVIOUR BY CUSTOMER TYPE 
-----------------------------------------------------------------
WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS delivered_orders
    FROM staging.orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),

customer_segments AS (
    SELECT
        customer_id,
        CASE
            WHEN delivered_orders = 1 THEN 'One-time'
            ELSE 'Repeat'
        END AS customer_type
    FROM customer_orders
),

customer_sales AS (
    SELECT
        cs.customer_id,
        cs.customer_type,
        SUM(oi.quantity) AS units_sold
    FROM customer_segments cs
    JOIN staging.orders o
        ON cs.customer_id = o.customer_id
    JOIN staging.order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY
        cs.customer_id,
        cs.customer_type
),

customer_returns AS (
    SELECT
        customer_id,
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refunds_usd
    FROM staging.returns
    GROUP BY customer_id
)

SELECT
    cs.customer_type,

    COUNT(*) AS customers,

    COUNT(*) FILTER (
        WHERE COALESCE(cr.returned_units, 0) > 0
    ) AS customers_with_returns,

    SUM(cs.units_sold) AS units_sold,

    SUM(COALESCE(cr.returned_units, 0))
        AS returned_units,

    ROUND(
        100.0 * SUM(COALESCE(cr.returned_units, 0))
        / NULLIF(SUM(cs.units_sold), 0),
        2
    ) AS return_rate_pct,

    ROUND(
        SUM(COALESCE(cr.refunds_usd, 0)), 2
    ) AS refunds_usd

FROM customer_sales cs

LEFT JOIN customer_returns cr
    ON cs.customer_id = cr.customer_id

GROUP BY cs.customer_type
ORDER BY cs.customer_type;

------------------------------------------------------------------------------
-- How much refund value is associated with an average customer in each segment?
--------------------------------------------------------------------------------
WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS delivered_orders
    FROM staging.orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),

customer_segments AS (
    SELECT
        customer_id,
        CASE
            WHEN delivered_orders = 1 THEN 'One-time'
            ELSE 'Repeat'
        END AS customer_type
    FROM customer_orders
),

customer_returns AS (
    SELECT
        customer_id,
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refunds_usd
    FROM staging.returns
    GROUP BY customer_id
)

SELECT
    cs.customer_type,

    COUNT(*) AS customers,

    ROUND(
        SUM(COALESCE(cr.refunds_usd, 0))
        / COUNT(*), 2
    ) AS avg_refund_per_customer_usd,

    ROUND(
        SUM(COALESCE(cr.returned_units, 0))::NUMERIC
        / COUNT(*), 2
    ) AS avg_returned_units_per_customer,

    ROUND(
        SUM(COALESCE(cr.refunds_usd, 0))
        / NULLIF(
            COUNT(*) FILTER (
                WHERE COALESCE(cr.returned_units, 0) > 0
            ), 0
        ), 2
    ) AS avg_refund_per_customer_with_returns_usd

FROM customer_segments cs

LEFT JOIN customer_returns cr
    ON cs.customer_id = cr.customer_id

GROUP BY cs.customer_type
ORDER BY cs.customer_type;

------------------------------------------------------------------------------------

SELECT
    r.return_reason,
    SUM(r.quantity_returned) AS returned_units,
    ROUND(
        SUM(r.refund_amount_usd), 2
    ) AS refunds_usd,
    ROUND(
        SUM(r.refund_amount_usd)
        / NULLIF(SUM(r.quantity_returned), 0), 2
    ) AS avg_refund_per_unit_usd,
    COUNT(*) AS return_events
FROM staging.returns r
JOIN staging.products p
    ON r.product_id = p.product_id
WHERE p.category = 'Apparel'
GROUP BY r.return_reason
ORDER BY returned_units DESC;

-------------------------------------------------------------------------
WITH apparel_returns AS (
    SELECT
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refunds_usd
    FROM staging.returns r
    JOIN staging.products p
        ON r.product_id = p.product_id
    WHERE p.category = 'Apparel'
      AND r.return_reason = 'Wrong size or fit'
)

SELECT
    returned_units,
    ROUND(refunds_usd, 2) AS current_refunds_usd,

    ROUND(returned_units * 0.15, 2)
        AS estimated_prevented_units,

    ROUND(refunds_usd * 0.15, 2)
        AS estimated_avoided_refunds_usd,

    ROUND(refunds_usd * 0.85, 2)
        AS remaining_refund_exposure_usd

FROM apparel_returns;
