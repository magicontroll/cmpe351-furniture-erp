-- Q01. How many BOM lines and how much material cost does one unit of each product need?
-- Expected rows: 20.
SELECT p.item_id, i.code, i.name, count(b.material_id) AS bom_lines,
       CASE WHEN count(b.material_id) > 0 AND count(b.material_id) = count(s.price)
            THEN round(sum(b.net_quantity * (1 + b.waste_rate) * s.price), 2)
       END AS unit_material_cost
FROM erp.product AS p
JOIN erp.item AS i USING (item_id)
LEFT JOIN erp.bom AS b ON b.product_id = p.item_id
LEFT JOIN erp.supplier_offer AS s ON s.material_id = b.material_id AND s.preferred
GROUP BY p.item_id, i.code, i.name
ORDER BY i.code;

-- Q02. Which material and warehouse pairs need reordering, and who can supply them?
-- Expected rows: 1.
SELECT st.warehouse, st.item_code, st.item_name, st.available, i.reorder_point,
       s.name AS preferred_supplier, o.lead_time_days
FROM erp.v_stock_status AS st
JOIN erp.item AS i USING (item_id)
LEFT JOIN erp.supplier_offer AS o ON o.material_id = st.item_id AND o.preferred
LEFT JOIN erp.supplier AS s USING (supplier_id)
WHERE st.item_kind = 'MATERIAL' AND st.below_reorder
ORDER BY st.warehouse, st.item_code;

-- Q03a. Which customers have never placed an order? LEFT JOIN version.
-- Expected rows: 8.
SELECT c.customer_no, c.name, c.city
FROM erp.customer AS c
LEFT JOIN erp.sales_order AS o USING (customer_id)
WHERE o.sales_order_id IS NULL
ORDER BY c.customer_no;

-- Q03b. Which customers have never placed an order? NOT EXISTS version.
-- Expected rows: 8.
SELECT c.customer_no, c.name, c.city
FROM erp.customer AS c
WHERE NOT EXISTS (SELECT 1 FROM erp.sales_order AS o WHERE o.customer_id = c.customer_id)
ORDER BY c.customer_no;

-- Q04. What were net sales, order counts and average order values by order month in 2026?
-- Expected rows: 12.
SELECT sales_month, net_sales, order_count, average_order_value
FROM erp.v_monthly_sales
WHERE sales_month >= date '2026-01-01' AND sales_month < date '2027-01-01'
ORDER BY sales_month;

-- Q05. Which three customers in each city had the highest net sales?
-- Expected rows: 24.
WITH sales_by_customer AS (
    SELECT c.customer_no, c.name, c.city, sum(o.total) AS net_sales
    FROM erp.customer AS c JOIN erp.sales_order AS o USING (customer_id)
    WHERE o.status IN ('SHIPPED', 'INVOICED')
    GROUP BY c.customer_no, c.name, c.city
), ranked AS (
    SELECT *, row_number() OVER (PARTITION BY city ORDER BY net_sales DESC, customer_no) AS city_rank
    FROM sales_by_customer
)
SELECT city, city_rank, customer_no, name, net_sales
FROM ranked WHERE city_rank <= 3
ORDER BY city, city_rank;

-- Q06. Which sales representatives sold more than the average across all sales reps?
-- Expected rows: 3.
WITH reps AS (
    SELECT e.employee_id, e.name
    FROM erp.employee AS e JOIN erp.department AS d USING (department_id)
    WHERE d.name = 'Sales'
)
SELECT r.employee_id, r.name, coalesce(sum(o.total), 0) AS net_sales
FROM reps AS r
LEFT JOIN erp.sales_order AS o ON o.rep_id = r.employee_id AND o.status IN ('SHIPPED', 'INVOICED')
GROUP BY r.employee_id, r.name
HAVING coalesce(sum(o.total), 0) > (
    SELECT avg(rep_total)
    FROM (
        SELECT coalesce(sum(s.total), 0) AS rep_total
        FROM reps AS a
        LEFT JOIN erp.sales_order AS s ON s.rep_id = a.employee_id AND s.status IN ('SHIPPED', 'INVOICED')
        GROUP BY a.employee_id
    ) AS all_reps
)
ORDER BY net_sales DESC, r.employee_id;

-- Q07. Which products were not shipped in the final 90 days of the 2026 data?
-- Expected rows: 2.
SELECT i.code, i.name
FROM erp.product AS p JOIN erp.item AS i USING (item_id)
WHERE NOT EXISTS (
    SELECT 1
    FROM erp.sales_order_line AS l JOIN erp.sales_order AS o USING (sales_order_id)
    WHERE l.product_id = p.item_id
      AND o.shipped_at >= timestamptz '2027-01-01 00:00:00+03' - interval '2160 hours'
      AND o.shipped_at < timestamptz '2027-01-01 00:00:00+03'
)
ORDER BY i.code;

-- Q08. Which order totals differ from the sum of their rounded line amounts?
-- Expected rows: 0.
SELECT o.order_no, o.total AS stored_total, coalesce(sum(round(l.quantity * l.unit_price, 2)), 0) AS line_total
FROM erp.sales_order AS o LEFT JOIN erp.sales_order_line AS l USING (sales_order_id)
GROUP BY o.sales_order_id
HAVING o.total <> coalesce(sum(round(l.quantity * l.unit_price, 2)), 0)
ORDER BY o.order_no;

-- Q09. Which materials are in shortage when all planned work orders and stocks are combined?
-- Expected rows: 3.
WITH demand AS (
    SELECT b.material_id, sum(round(b.net_quantity * (1 + b.waste_rate) * w.quantity, 6)) AS required
    FROM erp.work_order AS w JOIN erp.bom AS b USING (product_id)
    WHERE w.status = 'PLANNED' GROUP BY b.material_id
), stocks AS (
    SELECT item_id, sum(available) AS available FROM erp.v_stock_status GROUP BY item_id
)
SELECT i.code, i.name, d.required, coalesce(s.available, 0) AS available,
       d.required - coalesce(s.available, 0) AS shortage
FROM demand AS d JOIN erp.item AS i ON i.item_id = d.material_id
LEFT JOIN stocks AS s ON s.item_id = d.material_id
WHERE d.required > coalesce(s.available, 0)
ORDER BY shortage DESC, i.code;

-- Q10. Who offers each material at the lowest price and how much more is the preferred offer?
-- Expected rows: 60.
WITH offers AS (
    SELECT o.*, row_number() OVER (PARTITION BY material_id ORDER BY price, supplier_id) AS price_rank
    FROM erp.supplier_offer AS o
)
SELECT i.code, i.name, s.name AS cheapest_supplier, b.price AS cheapest_price,
       p.price AS preferred_price, p.price - b.price AS savings
FROM erp.material AS m
JOIN erp.item AS i USING (item_id)
LEFT JOIN offers AS b ON b.material_id = m.item_id AND b.price_rank = 1
LEFT JOIN erp.supplier AS s ON s.supplier_id = b.supplier_id
LEFT JOIN erp.supplier_offer AS p ON p.material_id = m.item_id AND p.preferred
ORDER BY i.code;

-- Q11. Who manages each employee and how many employees are in that department?
-- Expected rows: 30.
SELECT e.employee_no, e.name, m.name AS manager, d.name AS department,
       count(*) OVER (PARTITION BY e.department_id) AS headcount
FROM erp.employee AS e
LEFT JOIN erp.employee AS m ON m.employee_id = e.manager_id
JOIN erp.department AS d ON d.department_id = e.department_id
ORDER BY e.employee_no;

-- Q12. Whose open balance exceeds 80% of their credit limit?
-- Expected rows: 3.
SELECT customer_no, name, credit_limit, open_balance
FROM erp.v_customer_balance
WHERE open_balance > credit_limit * 0.80
ORDER BY open_balance DESC, customer_no;

-- Q13. What was the average time from order to shipment by warehouse and shipment quarter?
-- Expected rows: 12.
SELECT w.code AS warehouse,
       date_trunc('quarter', o.shipped_at AT TIME ZONE 'Europe/Istanbul')::date AS quarter,
       round(avg(extract(epoch FROM o.shipped_at - o.ordered_at) / 86400), 2) AS average_days
FROM erp.sales_order AS o JOIN erp.warehouse AS w USING (warehouse_id)
WHERE o.shipped_at IS NOT NULL
GROUP BY w.code, quarter
ORDER BY w.code, quarter;

-- Q14. Which suppliers offer every input for the Mesa dining chair (P-001)?
-- Expected rows: 1.
SELECT s.supplier_no, s.name
FROM erp.supplier AS s
WHERE EXISTS (
    SELECT 1 FROM erp.bom AS b JOIN erp.item AS i ON i.item_id = b.product_id WHERE i.code = 'P-001'
)
AND NOT EXISTS (
    SELECT 1 FROM erp.bom AS b JOIN erp.item AS i ON i.item_id = b.product_id
    WHERE i.code = 'P-001'
      AND NOT EXISTS (
          SELECT 1 FROM erp.supplier_offer AS o
          WHERE o.supplier_id = s.supplier_id AND o.material_id = b.material_id
      )
)
ORDER BY s.supplier_no;

-- Q15. Which customer cities have a warehouse and which have none?
-- Expected rows: 8.
WITH without_warehouse AS (
    SELECT city FROM erp.customer EXCEPT SELECT city FROM erp.warehouse
), with_warehouse AS (
    SELECT city FROM erp.customer INTERSECT SELECT city FROM erp.warehouse
)
SELECT city, false AS has_warehouse FROM without_warehouse
UNION ALL
SELECT city, true AS has_warehouse FROM with_warehouse
ORDER BY has_warehouse DESC, city;

-- Q16. What is the stock value by warehouse at each item's last received purchase price?
-- Items with no purchase price are counted separately and excluded from the valuation.
-- Expected rows: 4.
WITH latest_prices AS (
    SELECT DISTINCT ON (l.material_id) l.material_id, l.unit_cost
    FROM erp.purchase_order_line AS l JOIN erp.purchase_receipt AS r USING (po_line_id)
    ORDER BY l.material_id, r.received_at DESC, r.receipt_id DESC
)
SELECT CASE WHEN grouping(s.warehouse) = 1 THEN 'TOTAL' ELSE s.warehouse END AS warehouse,
       round(coalesce(sum(s.on_hand * p.unit_cost), 0), 2) AS inventory_value,
       count(*) FILTER (WHERE p.unit_cost IS NULL AND s.on_hand > 0) AS unpriced_stock_positions
FROM erp.v_stock_status AS s
LEFT JOIN latest_prices AS p ON p.material_id = s.item_id
GROUP BY ROLLUP (s.warehouse)
ORDER BY grouping(s.warehouse), s.warehouse;

-- Q17. What percentage of non-cancelled orders shipped within seven days, by order month?
-- The denominator includes unshipped non-cancelled orders.
-- Expected rows: 12.
SELECT date_trunc('month', ordered_at AT TIME ZONE 'Europe/Istanbul')::date AS order_month,
       count(*) AS orders, count(*) FILTER (WHERE shipped_at - ordered_at <= interval '168 hours') AS on_time,
       round(100.0 * count(*) FILTER (WHERE shipped_at - ordered_at <= interval '168 hours') / count(*), 2)
           AS percent_within_seven_days
FROM erp.sales_order
WHERE status <> 'CANCELLED'
GROUP BY order_month ORDER BY order_month;

-- Q18. Which materials are in ABC classes by 2026 production consumption value?
-- Price at consumption uses the last received cost or the preferred offer before the first receipt.
-- Expected rows: 60.
WITH consumption AS (
    SELECT s.item_id, round(sum(-s.quantity_delta * coalesce(p.unit_cost, o.price)), 2) AS consumed_value
    FROM erp.stock_movement AS s
    LEFT JOIN LATERAL (
        SELECT l.unit_cost
        FROM erp.purchase_order_line AS l JOIN erp.purchase_receipt AS r USING (po_line_id)
        WHERE l.material_id = s.item_id AND r.received_at <= s.occurred_at
        ORDER BY r.received_at DESC, r.receipt_id DESC LIMIT 1
    ) AS p ON true
    LEFT JOIN erp.supplier_offer AS o ON o.material_id = s.item_id AND o.preferred
    WHERE s.movement_kind = 'PRODUCTION_OUT'
      AND s.occurred_at >= timestamptz '2026-01-01 00:00:00+03'
      AND s.occurred_at < timestamptz '2027-01-01 00:00:00+03'
    GROUP BY s.item_id
), ranked AS (
    SELECT i.code, i.name, coalesce(c.consumed_value, 0) AS consumed_value,
           sum(c.consumed_value) OVER () AS total_value,
           sum(c.consumed_value) OVER (
               ORDER BY c.consumed_value DESC NULLS LAST, i.code ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
           ) AS preceding_value
    FROM erp.material AS m JOIN erp.item AS i USING (item_id)
    LEFT JOIN consumption AS c USING (item_id)
)
SELECT code, name, consumed_value,
       CASE WHEN consumed_value = 0 THEN 'C'
            WHEN coalesce(preceding_value, 0) < total_value * 0.80 THEN 'A'
            WHEN preceding_value < total_value * 0.95 THEN 'B'
            ELSE 'C' END AS abc_class
FROM ranked ORDER BY consumed_value DESC, code;

-- Q19. How did the Istanbul warehouse's balance of material M-001 change after each movement?
-- Expected rows: 4.
SELECT s.movement_id, s.occurred_at AT TIME ZONE 'Europe/Istanbul' AS occurred_local,
       s.movement_kind, s.quantity_delta,
       sum(s.quantity_delta) OVER (ORDER BY s.occurred_at, s.movement_id ROWS UNBOUNDED PRECEDING)
           AS running_balance
FROM erp.stock_movement AS s
JOIN erp.warehouse AS w USING (warehouse_id)
JOIN erp.item AS i USING (item_id)
WHERE w.code = 'IST' AND i.code = 'M-001'
ORDER BY s.occurred_at, s.movement_id;

-- Q20. Which payments arrived after the due date and how much did each customer pay late?
-- Expected rows: 112.
SELECT c.customer_no, i.invoice_no, p.payment_ref, p.amount,
       (p.paid_at AT TIME ZONE 'Europe/Istanbul')::date
           - (i.due_at AT TIME ZONE 'Europe/Istanbul')::date AS days_late,
       sum(p.amount) OVER (PARTITION BY c.customer_id) AS customer_total_paid_late
FROM erp.payment AS p JOIN erp.invoice AS i USING (invoice_id)
JOIN erp.sales_order AS o USING (sales_order_id) JOIN erp.customer AS c USING (customer_id)
WHERE p.paid_at > i.due_at
ORDER BY c.customer_no, p.paid_at, p.payment_ref;
