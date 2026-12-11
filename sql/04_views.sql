CREATE VIEW erp.v_stock_status AS
WITH active_reservations AS (
    SELECT warehouse_id, product_id, sum(quantity) AS reserved
    FROM erp.reservation
    WHERE released_at IS NULL
    GROUP BY warehouse_id, product_id
), stock AS (
    SELECT w.warehouse_id, w.code AS warehouse, i.item_id, i.code AS item_code,
           i.name AS item_name, i.item_kind, i.reorder_point,
           coalesce(b.on_hand, 0) AS on_hand, coalesce(r.reserved, 0) AS reserved
    FROM erp.warehouse AS w
    CROSS JOIN erp.item AS i
    LEFT JOIN erp.stock_balance AS b USING (warehouse_id, item_id)
    LEFT JOIN active_reservations AS r
        ON r.warehouse_id = w.warehouse_id AND r.product_id = i.item_id
)
SELECT warehouse_id, warehouse, item_id, item_code, item_name, item_kind,
       on_hand, reserved, on_hand - reserved AS available,
       on_hand - reserved < reorder_point AS below_reorder
FROM stock;

CREATE VIEW erp.v_open_sales_orders AS
SELECT sales_order_id, order_no, customer_id, rep_id, warehouse_id, ordered_at, status, total
FROM erp.sales_order
WHERE status IN ('DRAFT', 'CONFIRMED')
WITH LOCAL CHECK OPTION;

CREATE VIEW erp.v_monthly_sales AS
SELECT date_trunc('month', ordered_at AT TIME ZONE 'Europe/Istanbul')::date AS sales_month,
       count(*) AS order_count, sum(total) AS net_sales, round(avg(total), 2) AS average_order_value
FROM erp.sales_order
WHERE status IN ('SHIPPED', 'INVOICED')
GROUP BY 1;

CREATE VIEW erp.v_customer_balance AS
WITH payments AS (
    SELECT invoice_id, sum(amount) AS paid FROM erp.payment GROUP BY invoice_id
), invoices AS (
    SELECT o.customer_id, sum(i.total - coalesce(p.paid, 0)) AS unpaid
    FROM erp.invoice AS i
    JOIN erp.sales_order AS o USING (sales_order_id)
    LEFT JOIN payments AS p USING (invoice_id)
    GROUP BY o.customer_id
), uninvoiced_orders AS (
    SELECT o.customer_id, sum(o.total) AS committed_net
    FROM erp.sales_order AS o
    WHERE o.status IN ('CONFIRMED', 'SHIPPED')
      AND NOT EXISTS (SELECT 1 FROM erp.invoice AS i WHERE i.sales_order_id = o.sales_order_id)
    GROUP BY o.customer_id
)
SELECT c.customer_id, c.customer_no, c.name, c.city, c.credit_limit,
       coalesce(i.unpaid, 0) AS unpaid_invoices,
       coalesce(o.committed_net, 0) AS uninvoiced_orders,
       coalesce(i.unpaid, 0) + coalesce(o.committed_net, 0) AS open_balance
FROM erp.customer AS c
LEFT JOIN invoices AS i USING (customer_id)
LEFT JOIN uninvoiced_orders AS o USING (customer_id);

CREATE VIEW erp.v_employee_directory AS
SELECT e.employee_id, e.employee_no, e.name, e.email, d.name AS department,
       e.manager_id, e.active
FROM erp.employee AS e
JOIN erp.department AS d USING (department_id);
