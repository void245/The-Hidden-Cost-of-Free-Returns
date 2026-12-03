---------------------------------------------------------
-------BUSINESS SPECIFIC DATA QUALITY VALIDATION---------
---------------------------------------------------------

---VALIDATE ALL NUMERIC VALUES BEFORE CALCULATIONS -----
SELECT 
	order_item_id ,
	quantity
FROM raw.order_items 
WHERE TRIM(quantity) !~ '^[0-9]+$'
	  or quantity is null
	  or trim(quantity) = '' ;

-----------------------------------------------------
select 
	return_id ,
	quantity_returned
FROM raw.returns 
WHERE TRIM(quantity_returned) !~ '^[0-9]+$'
	  OR quantity_returned IS NULL 
	  OR TRIM(quantity_returned) = '' ;
-----------------------------------------------------
SELECT
    return_id,
    refund_amount_usd
FROM raw.returns
WHERE TRIM(refund_amount_usd) !~ '^[0-9]+(\.[0-9]+)?$'
   OR refund_amount_usd IS NULL
   OR TRIM(refund_amount_usd) = '';
-------------------------------------------------------


---VALIDATE RETURN QUANTITY AGANIST PURCHASED QUANTITY----

WITH return_summary as(
	SELECT 
		order_item_id ,
		SUM(quantity_returned::INTEGER)AS total_returned
	FROM raw.returns
	GROUP BY order_item_id 
)

SELECT
	oi.order_item_id,
	oi.quantity::INTEGER AS purchased_quantity,
	rs.total_returned
FROM raw.order_items oi
JOIN return_summary rs 
ON oi.order_item_id = rs.order_item_id 
WHERE rs.total_returned > oi.quantity::INTEGER ;

---------------------------------------------------

---- VALIDTE REFUND AMOUNT AGAINST ITEM VALUE -----
----total refund must not exceed the referenced item's total value

WITH return_summary as(
	select 
		order_item_id ,
		SUM(refund_amount_usd::NUMERIC) AS total_refund_usd
	FROM raw.returns
	GROUP BY order_item_id 
)

SELECT 
	oi.order_item_id ,
	oi.line_total_usd :: NUMERIC AS item_value_usd,
	rs.total_refund_usd
FROM raw.order_items oi 
JOIN return_summary rs
on oi.order_item_id = rs.order_item_id 
WHERE total_refund_usd > oi.line_total_usd::NUMERIC ;

---------------------------------------------------
------------VALIDATE RETURN ELIGIBILITY------------
----RETURN SHOULD EXISTS ONLY FOR DELIVERED ITEMS 
SELECT 
	r.return_id ,
	r.order_id ,
	o.order_status 
FROM raw.returns r
JOIN raw.orders o
ON r.order_id = o.order_id 
WHERE LOWER(TRIM(o.order_status)) <> 'delivered' ;

---------------------------------------------------
--------VALIDATE CUSTOMER SIGNUP DATES-----------
-- AN ORDER SHOULD NOT EXIST BEFORE ITS CUSTOMERS SIGNUP DATE 

SELECT 
	o.order_id ,
	o.order_date ,
	c.customer_id  ,
	c.signup_date 
FROM raw.orders o
JOIN raw.customers c
ON o.customer_id = c.customer_id 
WHERE o.order_date :: DATE < c.signup_date::DATE ;

--------------------------------------------------
