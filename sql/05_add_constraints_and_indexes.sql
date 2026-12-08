--------------------------------------------------------
--------Add Primary Keys, Foreign Keys and Indexes------
--------------------------------------------------------

------------------------------------------------------
------ADDING PRIMARY KEY -----------
------------------------------------------------------
ALTER TABLE staging.customers
ADD CONSTRAINT pk_customers
PRIMARY KEY (customer_id) ;

ALTER TABLE staging.products 
ADD CONSTRAINT pk_products 
PRIMARY KEY (product_id);

ALTER TABLE staging.orders
ADD CONSTRAINT pk_orders
PRIMARY KEY (order_id);

ALTER TABLE staging.order_items 
ADD CONSTRAINT pk_order_items
PRIMARY KEY (order_item_id); 

ALTER TABLE staging.returns
ADD CONSTRAINT pk_returns
PRIMARY KEY (return_id);

------------------------------------------------------
-- adding foregin key ---
------------------------------------------------------

-- orders -> customers
ALTER TABLE staging.orders
ADD CONSTRAINT fk_orders_customers
FOREIGN KEY (customer_id)
REFERENCES staging.customers(customer_id) ;

-- Order_items -> orders
ALTER TABLE staging.order_items
ADD CONSTRAINT fk_items_orders
FOREIGN KEY (order_id)
REFERENCES staging.orders(order_id) ;

--order_items -> products
ALTER TABLE staging.order_items
ADD CONSTRAINT fk_items_products
FOREIGN KEY (product_id)
REFERENCES staging.products(product_id);

-- returns -> order items
ALTER TABLE staging.returns
ADD CONSTRAINT fk_returns_items
FOREIGN KEY (order_item_id)
REFERENCES staging.order_items(order_item_id);

-------------------------------------------------------
------------- ADDING INDEXES-------------------
-------------------------------------------------------
CREATE INDEX idx_orders_customer_id
ON staging.orders(customer_id);

CREATE INDEX idx_orders_order_date
ON staging.orders(order_date);

CREATE INDEX idx_items_order_id
ON staging.order_items(order_id);

CREATE INDEX idx_items_product_id
ON staging.order_items(product_id);

CREATE INDEX idx_returns_order_item_id
ON staging.returns(order_item_id);

CREATE INDEX idx_returns_order_id
ON staging.returns(order_id);

CREATE INDEX idx_returns_customer_id
ON staging.returns(customer_id);
------------------------------------------------------

SELECT
    tc.table_name,
    tc.constraint_name,
    tc.constraint_type
FROM information_schema.table_constraints tc
WHERE tc.table_schema = 'staging'
ORDER BY tc.table_name, tc.constraint_type;