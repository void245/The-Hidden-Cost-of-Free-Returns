--------------------------------------------------------
--Identify why customers return products
--------------------------------------------------------
SELECT
    return_reason,
    COUNT(*) AS return_events,
    SUM(quantity_returned) AS units_returned,
    SUM(refund_amount_usd) AS total_refund_usd,
    ROUND(
        100.0 * SUM(quantity_returned) /
        SUM(SUM(quantity_returned)) OVER (),
        2
    ) AS percentage_of_returned_units
FROM staging.returns
GROUP BY return_reason
ORDER BY units_returned DESC;

-----------------------------------------------------
-- Which products are responsible?

WITH return_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS returned_quantity,
        SUM(refund_amount_usd) AS refund_usd
    FROM staging.returns
    GROUP BY order_item_id
),
category_sales AS (
    SELECT
        p.category,
        SUM(oi.quantity) AS units_sold,
        SUM(COALESCE(rs.returned_quantity, 0)) AS units_returned,
        SUM(COALESCE(rs.refund_usd, 0)) AS refunds_usd
    FROM staging.order_items oi
    JOIN staging.orders o
        ON oi.order_id = o.order_id
    JOIN staging.products p
        ON oi.product_id = p.product_id
    LEFT JOIN return_summary rs
        ON oi.order_item_id = rs.order_item_id
    WHERE o.order_status = 'Delivered'
    GROUP BY p.category
)
SELECT
    category,
    units_sold,
    units_returned,
    ROUND(
        100.0 * units_returned / NULLIF(units_sold, 0),
        2
    ) AS unit_return_rate,
    ROUND(refunds_usd, 2) AS refunds_usd
FROM category_sales
ORDER BY unit_return_rate DESC;

-------------------------------------------------------
--Identify problematic individual products
-------------------------------------------------------

WITH return_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS returned_quantity,
        SUM(refund_amount_usd) AS refund_usd
    FROM staging.returns
    GROUP BY order_item_id
),
product_performance AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        SUM(oi.quantity) AS units_sold,
        SUM(COALESCE(rs.returned_quantity, 0)) AS units_returned,
        SUM(COALESCE(rs.refund_usd, 0)) AS refunds_usd
    FROM staging.order_items oi
    JOIN staging.orders o
        ON oi.order_id = o.order_id
    JOIN staging.products p
        ON oi.product_id = p.product_id
    LEFT JOIN return_summary rs
        ON oi.order_item_id = rs.order_item_id
    WHERE o.order_status = 'Delivered'
    GROUP BY
        p.product_id,
        p.product_name,
        p.category
)
SELECT
    product_id,
    product_name,
    category,
    units_sold,
    units_returned,
    ROUND(
        100.0 * units_returned / NULLIF(units_sold, 0),
        2
    ) AS return_rate,
    ROUND(refunds_usd, 2) AS refunds_usd
FROM product_performance
WHERE units_sold >= 30
ORDER BY return_rate DESC, refunds_usd DESC
LIMIT 15;
----------------------------------------------------
-- Investigate why these products are returned
----------------------------------------------------
SELECT
    p.product_id,
    p.product_name,
    r.return_reason,
    COUNT(*) AS return_events,
    SUM(r.quantity_returned) AS units_returned,
    ROUND(SUM(r.refund_amount_usd), 2) AS refund_usd,
    ROUND(
        100.0 * SUM(r.quantity_returned) /
        SUM(SUM(r.quantity_returned)) OVER (
            PARTITION BY p.product_id
        ),
        2
    ) AS percentage_of_product_returns
FROM staging.returns r
JOIN staging.order_items oi
    ON r.order_item_id = oi.order_item_id
JOIN staging.products p
    ON oi.product_id = p.product_id
WHERE p.product_id IN (
    'PRD-0062',
    'PRD-0028',
    'PRD-0015',
    'PRD-0068',
    'PRD-0008'
)
GROUP BY
    p.product_id,
    p.product_name,
    r.return_reason
ORDER BY
    p.product_id,
    units_returned DESC;

----------------------------------------------------
--Is the sizing problem concentrated in particular subcategories?

WITH return_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refunds_usd,
        SUM(quantity_returned) FILTER (
            WHERE return_reason = 'Wrong size or fit'
        ) AS sizing_returned_units
    FROM staging.returns
    GROUP BY order_item_id
)
SELECT
    p.subcategory,
    SUM(oi.quantity) AS units_sold,
    SUM(COALESCE(rs.returned_units, 0)) AS units_returned,
    SUM(COALESCE(rs.sizing_returned_units, 0)) AS sizing_returned_units,
    ROUND(
        100.0 * SUM(COALESCE(rs.returned_units, 0))
        / NULLIF(SUM(oi.quantity), 0),
        2
    ) AS overall_return_rate,
    ROUND(
        100.0 * SUM(COALESCE(rs.sizing_returned_units, 0))
        / NULLIF(SUM(rs.returned_units), 0),
        2
    ) AS sizing_share_of_returns,
    ROUND(
        SUM(COALESCE(rs.refunds_usd, 0)),
        2
    ) AS refunds_usd
FROM staging.order_items oi
JOIN staging.orders o
    ON oi.order_id = o.order_id
JOIN staging.products p
    ON oi.product_id = p.product_id
LEFT JOIN return_summary rs
    ON oi.order_item_id = rs.order_item_id
WHERE o.order_status = 'Delivered'
  AND p.category = 'Apparel'
GROUP BY p.subcategory
ORDER BY overall_return_rate DESC;

----------------------------------------------------
--Are customers in certain countries returning products more frequently,
--and are those returns driven by sizing, product quality, or delivery problems?

WITH return_summary AS (
    SELECT
        order_item_id,
        SUM(quantity_returned) AS returned_units,
        SUM(refund_amount_usd) AS refunds_usd
    FROM staging.returns
    GROUP BY order_item_id
)
SELECT
    o.shipping_country,
    COUNT(DISTINCT o.order_id) AS delivered_orders,
    SUM(oi.quantity) AS units_sold,
    SUM(COALESCE(rs.returned_units, 0)) AS units_returned,
    ROUND(
        100.0 * SUM(COALESCE(rs.returned_units, 0))
        / NULLIF(SUM(oi.quantity), 0),
        2
    ) AS unit_return_rate,
    ROUND(SUM(COALESCE(rs.refunds_usd, 0)), 2) AS refunds_usd
FROM staging.orders o
JOIN staging.order_items oi
    ON o.order_id = oi.order_id
LEFT JOIN return_summary rs
    ON oi.order_item_id = rs.order_item_id
WHERE o.order_status = 'Delivered'
GROUP BY o.shipping_country
HAVING SUM(oi.quantity) >= 200
ORDER BY unit_return_rate DESC;

-------------------------------------------------------------------------------------------------------------------
-- Find out WHY countries have different return rates
-------------------------------------------------------------------------------------------------------------------

SELECT
    o.shipping_country,
    r.return_reason,
    SUM(r.quantity_returned) AS units_returned,
    ROUND(SUM(r.refund_amount_usd), 2) AS refunds_usd,
    ROUND(
        100.0 * SUM(r.quantity_returned) /
        SUM(SUM(r.quantity_returned)) OVER (
            PARTITION BY o.shipping_country
        ),
        2
    ) AS percentage_of_country_returns
FROM staging.returns r
JOIN staging.orders o
    ON r.order_id = o.order_id
GROUP BY
    o.shipping_country,
    r.return_reason
ORDER BY
    o.shipping_country,
    units_returned DESC;
