-- Deterministic sample data. Run after 01_schema.sql in a fresh database.
SET LOCAL TIME ZONE 'Europe/Istanbul';

INSERT INTO erp.department (name) VALUES
    ('Sales'), ('Warehouse'), ('Production'), ('Purchasing'), ('Finance'), ('HR');

WITH staff AS (
    SELECT n, given_name, family_name,
           1 + (n - 1) * 6 / 30 AS department_id,
           row_number() OVER (PARTITION BY 1 + (n - 1) * 6 / 30 ORDER BY n) AS team_position
    FROM unnest(
        ARRAY['Deniz','Ece','Mert','Asli','Can','Elif','Arda','Aylin','Eren','Selin',
              'Cem','Ipek','Seda','Ozan','Emre','Derya','Efe','Yasemin','Umut','Sibel',
              'Irem','Sarp','Nehir','Burak','Ada','Pelin','Ali','Ayse','Kerem','Melis'],
        ARRAY['Demir','Yilmaz','Kaya','Aydin','Koc','Arslan','Celik','Yildiz','Ozturk','Aksoy',
              'Kurt','Dogan','Kaplan','Kilic','Polat','Erdem','Guler','Yilmaz','Keskin','Acar',
              'Tekin','Bora','Gunes','Tan','Aslan','Sahin','Yalcin','Altin','Bulut','Sari']
    ) WITH ORDINALITY AS people(given_name, family_name, n)
)
INSERT INTO erp.employee (employee_no, department_id, name, email, salary)
SELECT 'EMP-' || lpad(n::text, 3, '0'), department_id, given_name || ' ' || family_name,
       lower(given_name || '.' || family_name) || '@cinar.example',
       32000 + department_id * 1500 + (n % 5) * 950
       + CASE WHEN team_position = 1 THEN 9500 ELSE 0 END
FROM staff ORDER BY n;

UPDATE erp.employee AS e
SET manager_id = m.employee_id
FROM (
    SELECT department_id, min(employee_id) AS employee_id
    FROM erp.employee GROUP BY department_id
) AS m
WHERE e.department_id = m.department_id AND e.employee_id <> m.employee_id;

INSERT INTO erp.warehouse (code, city, address) VALUES
    ('IST', 'Istanbul', 'Ikitelli Organize Sanayi, Basaksehir'),
    ('ANK', 'Ankara', 'Sincan Organize Sanayi, Sincan'),
    ('IZM', 'Izmir', 'Ataturk Organize Sanayi, Cigli');

WITH names AS (
    SELECT n, given_name, family_name
    FROM unnest(ARRAY['Ahmet','Burcu','Canan','Deniz','Elvan','Firat','Gizem','Hande'],
                ARRAY['Acar','Aksu','Bayrak','Duman','Ekin','Erdem','Gul','Karaca'])
         WITH ORDINALITY AS person(given_name, family_name, n)
), businesses AS (
    SELECT name, n
    FROM unnest(ARRAY['Ada Tasarim','Mavi Ofis','Kuzey Mimarlik','Sahil Konut',
                      'Rota Dekor','Kent Yapi','Orman Mobilya'])
         WITH ORDINALITY AS company(name, n)
)
INSERT INTO erp.customer (customer_no, name, city, credit_limit)
SELECT 'C-' || lpad((b.n * 8 - 8 + p.n)::text, 3, '0'),
       CASE WHEN b.n % 2 = 0 THEN p.given_name || ' ' || p.family_name || ' Design'
            ELSE b.name || ' ' || p.family_name END,
       (ARRAY['Istanbul','Ankara','Izmir','Bursa','Antalya','Eskisehir','Konya','Kayseri'])[p.n],
       CASE b.n * 8 - 8 + p.n
           WHEN 7 THEN 116000
           WHEN 20 THEN 108000
           WHEN 35 THEN 120000
           WHEN 39 THEN 118000
           ELSE 84000 + ((p.n + b.n) % 6) * 9000
       END
FROM businesses AS b CROSS JOIN names AS p
ORDER BY b.n, p.n;

INSERT INTO erp.customer_phone (customer_id, phone)
SELECT customer_id, '+90 555 014 ' || lpad(customer_id::text, 4, '0')
FROM erp.customer;

INSERT INTO erp.supplier (supplier_no, name, city)
SELECT 'SUP-' || lpad(n::text, 2, '0'), name,
       (ARRAY['Bursa','Istanbul','Ankara','Izmir','Kocaeli','Konya'])[(n - 1) % 6 + 1]
FROM unnest(ARRAY['Erguvan Kereste','Bati Panel','Koru Orman Urunleri','Doruk Levha',
                  'Anadolu Ahsap','Kavak Kaplama','Ege Baglanti','Sedir Donanim',
                  'Renk Kimya','Birlik Boya','Kent Ambalaj','Marmara Mobilya Tedarik'])
     WITH ORDINALITY AS vendor(name, n)
ORDER BY n;

INSERT INTO erp.item (code, name, item_kind, unit, reorder_point)
SELECT 'P-' || lpad(n::text, 3, '0'), name, 'PRODUCT', 'piece', 22 + n % 12
FROM unnest(ARRAY['Mesa dining chair','Moda oak chair','Lale lounge chair','Sahil bar stool',
                  'Koru desk','Ada writing desk','Riva meeting table','Mira dining table',
                  'Kuzey side table','Sedir coffee table','Rota bookcase','Kent shelf',
                  'Narin console','Mavi bedside cabinet','Gunes wardrobe','Deniz cabinet',
                  'Bahar kitchen unit','Defne TV stand','Atlas filing cabinet','Pera wall shelf'])
     WITH ORDINALITY AS product(name, n)
ORDER BY n;

INSERT INTO erp.product (item_id, list_price)
SELECT item_id, 1250 + (item_id % 5) * 180 + (item_id / 5) * 580
FROM erp.item WHERE item_kind = 'PRODUCT';

INSERT INTO erp.item (code, name, item_kind, unit, reorder_point)
SELECT 'M-' || lpad(((family.n - 1) * 5 + grade.n)::text, 3, '0'),
       family.name || ' - ' || grade.name, 'MATERIAL',
       CASE WHEN family.n <= 6 THEN 'm2' WHEN family.n <= 8 THEN 'box'
            WHEN family.n <= 10 THEN 'kg' ELSE 'pack' END,
       115 + 18 * ((family.n + grade.n) % 9)
FROM unnest(ARRAY['Oak board','Birch plywood','Walnut panel','Beech board','Pine plank',
                  'Ash veneer','Cabinet hinge','Confirmat screw','Wood adhesive','Clear finish',
                  'Corner protector','Export carton']) WITH ORDINALITY AS family(name, n)
CROSS JOIN unnest(ARRAY['standard','compact','medium','large','premium'])
     WITH ORDINALITY AS grade(name, n)
ORDER BY family.n, grade.n;

INSERT INTO erp.material (item_id, description)
SELECT item_id, name || ' for furniture manufacturing'
FROM erp.item WHERE item_kind = 'MATERIAL';

INSERT INTO erp.bom (product_id, material_id, net_quantity, waste_rate)
SELECT p.item_id, components.material_id, components.quantity, components.waste
FROM erp.product AS p
CROSS JOIN LATERAL (VALUES
    (21 + ((p.item_id - 1) % 6) * 5 + p.item_id % 5, 1.70 + (p.item_id % 5) * 0.45, 0.06),
    (51 + p.item_id % 10, 0.12 + (p.item_id % 3) * 0.04, 0.02),
    (61 + p.item_id % 10, 0.25 + (p.item_id % 4) * 0.05, 0.04)
) AS components(material_id, quantity, waste);

WITH quotes AS (
    SELECT m.item_id, 1 + (m.item_id - 21) / 5 AS preferred_supplier,
           12 + ((m.item_id - 21) % 30) * 4.25 AS base_price
    FROM erp.material AS m
)
INSERT INTO erp.supplier_offer (supplier_id, material_id, price, lead_time_days, preferred)
SELECT preferred_supplier, item_id, base_price, 2 + item_id % 4, true
FROM quotes
UNION ALL
SELECT CASE WHEN preferred_supplier = 12 THEN 1 ELSE 12 END,
       item_id, round(base_price * CASE WHEN item_id % 3 = 0 THEN 0.95 ELSE 1.12 END, 2),
       5 + item_id % 5, false
FROM quotes;

INSERT INTO erp.purchase_order (po_no, supplier_id, warehouse_id, ordered_at, status)
SELECT 'PO-26-' || lpad(n::text, 3, '0'), 1 + (n - 1) % 12,
       1 + ((n - 1) / 12 + n - 1) % 3,
       make_date(2026, ((n - 1) / 9) + 1, 2 + (n - 1) % 9) + time '09:00',
       CASE WHEN n % 9 = 0 THEN 'PARTIAL'::erp.purchase_status ELSE 'RECEIVED' END
FROM generate_series(1, 108) AS series(n) ORDER BY n;

INSERT INTO erp.purchase_order_line (purchase_order_id, line_no, material_id, quantity, unit_cost)
SELECT p.purchase_order_id, line_no, o.material_id,
       36 + (p.purchase_order_id * 13 + line_no * 17) % 110,
       round(o.price * (1 + (p.purchase_order_id % 7) * 0.008), 2)
FROM erp.purchase_order AS p
CROSS JOIN generate_series(1, 3) AS lines(line_no)
JOIN erp.supplier_offer AS o
  ON o.supplier_id = p.supplier_id
 AND o.material_id = 21 + (p.supplier_id - 1) * 5 + (p.purchase_order_id / 12 + line_no) % 5
ORDER BY p.purchase_order_id, line_no;

INSERT INTO erp.purchase_receipt (po_line_id, quantity, received_at)
SELECT l.po_line_id, delivery.quantity, p.ordered_at + delivery.days * interval '1 day'
FROM erp.purchase_order AS p
JOIN erp.purchase_order_line AS l USING (purchase_order_id)
CROSS JOIN LATERAL (VALUES (floor(l.quantity * 0.6), 2), (l.quantity - floor(l.quantity * 0.6), 5))
    AS delivery(quantity, days)
WHERE delivery.days = 2 OR p.status = 'RECEIVED'
ORDER BY l.po_line_id, delivery.days;

INSERT INTO erp.work_order (work_order_no, product_id, warehouse_id, quantity, status, planned_at, completed_at)
SELECT 'WO-26-' || lpad(n::text, 3, '0'), 1 + (n * 7) % 20, 1 + (n - 1) % 3,
       CASE WHEN n % 5 IN (0, 4) THEN 95 + n % 32 ELSE 8 + n % 15 END,
       CASE WHEN n % 5 IN (0, 4) THEN 'PLANNED'::erp.work_status ELSE 'COMPLETED' END,
       make_date(2026, (n - 1) / 5 + 1, 6 + n % 5) + time '09:30',
       CASE WHEN n % 5 IN (1, 2, 3) THEN make_date(2026, (n - 1) / 5 + 1, 10 + n % 5) + time '16:00' END
FROM generate_series(1, 60) AS series(n) ORDER BY n;

WITH orders AS (
    SELECT n, make_date(2026, (n - 1) / 35 + 1, 2 + (n * 7) % 15) + time '10:00' AS ordered,
           CASE n % 20
               WHEN 0 THEN 'DRAFT'::erp.sales_status
               WHEN 1 THEN 'CANCELLED'
               WHEN 2 THEN 'CONFIRMED'
               WHEN 3 THEN 'CONFIRMED'
               ELSE 'INVOICED'
           END AS status
    FROM generate_series(1, 420) AS series(n)
)
INSERT INTO erp.sales_order (order_no, customer_id, rep_id, warehouse_id, ordered_at, status, shipped_at)
SELECT 'SO-26-' || lpad(n::text, 3, '0'), 1 + (n * 17) % 48, 1 + (n / 3) % 5,
       1 + (n - 1) % 3, ordered, status,
       CASE WHEN status = 'INVOICED' THEN ordered + (2 + n % 9) * interval '1 day' END
FROM orders ORDER BY n;

INSERT INTO erp.sales_order_line (sales_order_id, line_no, product_id, quantity, unit_price)
SELECT o.sales_order_id, line_no, p.item_id,
       1 + (o.sales_order_id * 13 + line_no) % 5,
       round(p.list_price * (0.93 + (o.sales_order_id % 7) * 0.01), 2)
FROM erp.sales_order AS o
CROSS JOIN generate_series(1, 3) AS lines(line_no)
JOIN erp.product AS p ON p.item_id =
    CASE WHEN o.ordered_at < timestamptz '2026-10-01 00:00:00+03' THEN 1 + (o.sales_order_id * 11 + line_no * 7) % 20
         ELSE 1 + (o.sales_order_id * 11 + line_no * 7) % 18 END;

UPDATE erp.sales_order AS o SET total = line_totals.net
FROM (
    SELECT sales_order_id, sum(round(quantity * unit_price, 2)) AS net
    FROM erp.sales_order_line GROUP BY sales_order_id
) AS line_totals
WHERE o.sales_order_id = line_totals.sales_order_id;

INSERT INTO erp.invoice (invoice_no, sales_order_id, issued_at, due_at, net)
SELECT 'INV-26-' || lpad(sales_order_id::text, 3, '0'), sales_order_id,
       shipped_at + interval '1 day', shipped_at + interval '9 days', total
FROM erp.sales_order WHERE status = 'INVOICED' ORDER BY sales_order_id;

INSERT INTO erp.invoice_line (invoice_id, line_no, sales_order_id, sales_line_no, quantity, unit_price)
SELECT i.invoice_id, l.line_no, l.sales_order_id, l.line_no, l.quantity, l.unit_price
FROM erp.invoice AS i JOIN erp.sales_order_line AS l USING (sales_order_id);

INSERT INTO erp.payment (payment_ref, invoice_id, paid_at, amount, method)
SELECT i.invoice_no || '-' || part, i.invoice_id, payment.paid, payment.amount,
       CASE WHEN i.invoice_id % 4 = 0 THEN 'CARD' ELSE 'WIRE' END
FROM erp.invoice AS i
CROSS JOIN LATERAL (VALUES
    (1, i.issued_at + interval '2 days', round(i.total * 0.4, 2)),
    (2, i.due_at + (-3 + i.invoice_id % 7) * interval '1 day', i.total - round(i.total * 0.4, 2))
) AS payment(part, paid, amount)
WHERE (part = 1 OR i.invoice_id % 5 <> 0) AND payment.paid < timestamptz '2027-01-01 00:00:00+03';

-- Load historical movements first, then derive the M2 opening/current balances from the ledger.
INSERT INTO erp.stock_movement
    (warehouse_id, item_id, movement_kind, quantity_delta, occurred_at, created_by, reason)
SELECT w.warehouse_id, i.item_id, 'ADJUSTMENT',
       CASE WHEN i.item_kind = 'PRODUCT' THEN 200 + (w.warehouse_id * 7 + i.item_id) % 40
            ELSE 155 + (w.warehouse_id * 17 + i.item_id * 11) % 125 END,
       timestamptz '2026-01-01 08:00:00+03', 6, 'Opening cycle count'
FROM erp.warehouse AS w CROSS JOIN erp.item AS i;

INSERT INTO erp.stock_movement
    (warehouse_id, item_id, movement_kind, quantity_delta, occurred_at, created_by, receipt_id)
SELECT p.warehouse_id, l.material_id, 'RECEIPT', r.quantity, r.received_at, 7, r.receipt_id
FROM erp.purchase_receipt AS r
JOIN erp.purchase_order_line AS l USING (po_line_id)
JOIN erp.purchase_order AS p USING (purchase_order_id);

INSERT INTO erp.stock_movement
    (warehouse_id, item_id, movement_kind, quantity_delta, occurred_at, created_by, work_order_id)
SELECT w.warehouse_id, b.material_id, 'PRODUCTION_OUT',
       -round(b.net_quantity * (1 + b.waste_rate) * w.quantity, 6), w.completed_at, 11, w.work_order_id
FROM erp.work_order AS w JOIN erp.bom AS b ON b.product_id = w.product_id
WHERE w.status = 'COMPLETED';

INSERT INTO erp.stock_movement
    (warehouse_id, item_id, movement_kind, quantity_delta, occurred_at, created_by, work_order_id)
SELECT warehouse_id, product_id, 'PRODUCTION_IN', quantity, completed_at, 11, work_order_id
FROM erp.work_order WHERE status = 'COMPLETED';

INSERT INTO erp.stock_movement
    (warehouse_id, item_id, movement_kind, quantity_delta, occurred_at, created_by, sales_order_id)
SELECT o.warehouse_id, l.product_id, 'ISSUE', -sum(l.quantity), o.shipped_at, 6, o.sales_order_id
FROM erp.sales_order AS o JOIN erp.sales_order_line AS l USING (sales_order_id)
WHERE o.shipped_at IS NOT NULL
GROUP BY o.warehouse_id, l.product_id, o.shipped_at, o.sales_order_id;

INSERT INTO erp.stock_movement
    (warehouse_id, item_id, movement_kind, quantity_delta, occurred_at, created_by, transfer_ref, reason)
VALUES
    (1, 21, 'TRANSFER', -18, '2026-08-20 12:00:00+03', 8, '79a5df9e-037f-4ec0-a104-8e88f612b105', 'Rebalance oak stock'),
    (2, 21, 'TRANSFER',  18, '2026-08-20 12:00:00+03', 8, '79a5df9e-037f-4ec0-a104-8e88f612b105', 'Rebalance oak stock');

INSERT INTO erp.stock_balance (warehouse_id, item_id, on_hand)
SELECT warehouse_id, item_id, sum(quantity_delta)
FROM erp.stock_movement GROUP BY warehouse_id, item_id;

INSERT INTO erp.reservation (sales_order_id, line_no, warehouse_id, product_id, quantity, released_at)
SELECT o.sales_order_id, l.line_no, o.warehouse_id, l.product_id, l.quantity, o.shipped_at
FROM erp.sales_order AS o JOIN erp.sales_order_line AS l USING (sales_order_id)
WHERE o.status IN ('CONFIRMED', 'INVOICED');
