SELECT 'customers' AS table_name, COUNT(*) AS total_rows
FROM raw.customers
UNION ALL
SELECT 'products', COUNT(*) FROM raw.products
UNION ALL
SELECT 'orders', COUNT(*) FROM raw.orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM raw.order_items
UNION ALL
SELECT 'returns', COUNT(*) FROM raw.returns;

SELECT * FROM raw.orders LIMIT 10;
SELECT * FROM raw.returns LIMIT 10;

SELECT customer_id, COUNT(*) AS occurrences
FROM raw.customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

SELECT product_id, COUNT(*) AS occurrences
FROM raw.products
GROUP BY product_id
HAVING COUNT(*) > 1;

SELECT order_id, COUNT(*) AS occurrences
FROM raw.orders
GROUP BY order_id
HAVING COUNT(*) > 1;

SELECT order_item_id, COUNT(*) AS occurrences
FROM raw.order_items
GROUP BY order_item_id
HAVING COUNT(*) > 1;

SELECT return_id, COUNT(*) AS occurrences
FROM raw.returns
GROUP BY return_id
HAVING COUNT(*) > 1;

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (
        WHERE customer_id IS NULL OR TRIM(customer_id) = ''
    ) AS missing_customer_id,
    COUNT(*) FILTER (
        WHERE signup_date IS NULL OR TRIM(signup_date) = ''
    ) AS missing_signup_date,
    COUNT(*) FILTER (
        WHERE country IS NULL OR TRIM(country) = ''
    ) AS missing_country
FROM raw.customers;

SELECT o.order_id, o.customer_id
FROM raw.orders o
LEFT JOIN raw.customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

SELECT oi.order_item_id, oi.order_id
FROM raw.order_items oi
LEFT JOIN raw.orders o ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

SELECT oi.order_item_id, oi.product_id
FROM raw.order_items oi
LEFT JOIN raw.products p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL;

SELECT
    r.return_id,
    r.order_id AS return_order_id,
    oi.order_id AS actual_order_id,
    r.product_id AS return_product_id,
    oi.product_id AS actual_product_id
FROM raw.returns r
JOIN raw.order_items oi ON r.order_item_id = oi.order_item_id
WHERE r.order_id <> oi.order_id
   OR r.product_id <> oi.product_id;
