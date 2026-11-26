-- S1 B2 lossless sample check. Temporary objects only; always rollback.
\set ON_ERROR_STOP on
BEGIN;
CREATE TEMP TABLE source_sales (
 order_no text, order_date date, customer_no text, customer_name text,
 customer_city text, customer_phones text, rep_id text, rep_name text,
 product_code text, product_name text, list_price numeric,
 unit_price numeric, quantity numeric, warehouse_code text, warehouse_city text,
 PRIMARY KEY(order_no,product_code)
);
INSERT INTO source_sales VALUES
 ('O1','2026-01-02','C1','Ayse Kaya','Istanbul','0212 555 10 10, 0532 555 20 20','R1','Deniz Acar','P1','Oak chair',1500,1400,2,'IST','Istanbul'),
 ('O1','2026-01-02','C1','Ayse Kaya','Istanbul','0212 555 10 10, 0532 555 20 20','R1','Deniz Acar','P2','Dining table',8000,7500,1,'IST','Istanbul'),
 ('O2','2026-02-03','C1','Ayse Kaya','Istanbul','0212 555 10 10, 0532 555 20 20','R2','Ece Demir','P1','Oak chair',1500,1450,4,'ANK','Ankara'),
 ('O3','2026-03-04','C2','Mert Yilmaz','Izmir','0533 555 30 30','R1','Deniz Acar','P2','Dining table',8000,7800,1,'IZM','Izmir'),
 ('O4','2026-04-05','C3','Selin Aras','Bursa',NULL,'R2','Ece Demir','P1','Oak chair',1500,1500,3,'IST','Istanbul');
CREATE TEMP TABLE n_customer AS SELECT DISTINCT customer_no,customer_name,customer_city FROM source_sales;
ALTER TABLE n_customer ADD PRIMARY KEY(customer_no);
CREATE TEMP TABLE n_phone AS
 SELECT DISTINCT customer_no, btrim(phone) AS phone
 FROM source_sales CROSS JOIN LATERAL unnest(string_to_array(customer_phones,',')) AS p(phone);
ALTER TABLE n_phone ADD PRIMARY KEY(customer_no,phone);
CREATE TEMP TABLE n_rep AS SELECT DISTINCT rep_id,rep_name FROM source_sales;
ALTER TABLE n_rep ADD PRIMARY KEY(rep_id);
CREATE TEMP TABLE n_warehouse AS SELECT DISTINCT warehouse_code,warehouse_city FROM source_sales;
ALTER TABLE n_warehouse ADD PRIMARY KEY(warehouse_code);
CREATE TEMP TABLE n_product AS SELECT DISTINCT product_code,product_name,list_price FROM source_sales;
ALTER TABLE n_product ADD PRIMARY KEY(product_code);
CREATE TEMP TABLE n_order AS SELECT DISTINCT order_no,order_date,customer_no,rep_id,warehouse_code FROM source_sales;
ALTER TABLE n_order ADD PRIMARY KEY(order_no);
CREATE TEMP TABLE n_line AS SELECT order_no,product_code,unit_price,quantity FROM source_sales;
ALTER TABLE n_line ADD PRIMARY KEY(order_no,product_code);
CREATE TEMP VIEW atomic_source AS SELECT order_no,order_date,customer_no,customer_name,customer_city,
 rep_id,rep_name,product_code,product_name,list_price,unit_price,quantity,warehouse_code,warehouse_city FROM source_sales;
CREATE TEMP VIEW atomic_rebuilt AS SELECT o.order_no,o.order_date,c.customer_no,c.customer_name,c.customer_city,
 r.rep_id,r.rep_name,p.product_code,p.product_name,p.list_price,l.unit_price,l.quantity,w.warehouse_code,w.warehouse_city
 FROM n_order o JOIN n_customer c USING(customer_no) JOIN n_rep r USING(rep_id)
 JOIN n_warehouse w USING(warehouse_code) JOIN n_line l USING(order_no) JOIN n_product p USING(product_code);
CREATE TEMP VIEW canonical_source AS
 SELECT s.order_no, (SELECT string_agg(btrim(x),', ' ORDER BY btrim(x))
 FROM unnest(string_to_array(s.customer_phones,',')) AS p(x)) AS phones, s.product_code FROM source_sales s;
CREATE TEMP VIEW canonical_rebuilt AS
 SELECT a.order_no,p.phones,a.product_code FROM atomic_rebuilt a LEFT JOIN
 (SELECT customer_no,string_agg(phone,', ' ORDER BY phone) AS phones FROM n_phone GROUP BY customer_no) p USING(customer_no);
DO $$
BEGIN
 IF EXISTS ((SELECT * FROM atomic_source EXCEPT ALL SELECT * FROM atomic_rebuilt)
 UNION ALL (SELECT * FROM atomic_rebuilt EXCEPT ALL SELECT * FROM atomic_source)) THEN
 RAISE EXCEPTION 'FAIL: atomic decomposition mismatch'; END IF;
 IF EXISTS ((SELECT * FROM canonical_source EXCEPT ALL SELECT * FROM canonical_rebuilt)
 UNION ALL (SELECT * FROM canonical_rebuilt EXCEPT ALL SELECT * FROM canonical_source)) THEN
 RAISE EXCEPTION 'FAIL: telephone reconstruction mismatch'; END IF;
 RAISE NOTICE 'PASS: atomic and telephone reconstructions match in both directions';
END $$;
ROLLBACK;
