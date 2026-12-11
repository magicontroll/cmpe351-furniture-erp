BEGIN;

DO $$
DECLARE
    draft_key bigint;
BEGIN
    IF (SELECT count(*) FROM pg_tables WHERE schemaname = 'erp') <> 24
        OR (SELECT count(*) FROM erp.warehouse) <> 3
        OR (SELECT count(*) FROM erp.department) <> 6
        OR (SELECT count(*) FROM erp.employee) < 25
        OR (SELECT count(*) FROM erp.customer) < 50
        OR (SELECT count(DISTINCT city) FROM erp.customer) < 8
        OR (SELECT count(*) FROM erp.supplier) < 12
        OR (SELECT count(*) FROM erp.product) < 20
        OR (SELECT count(*) FROM erp.material) < 60
        OR (SELECT count(*) FROM erp.supplier_offer) < 120
        OR (SELECT count(*) FROM erp.sales_order) < 400
        OR (SELECT count(*) FROM erp.sales_order_line) < 1200
        OR (SELECT count(*) FROM erp.purchase_order) < 100
        OR (SELECT count(*) FROM erp.work_order) < 60
        OR (SELECT count(*) FROM erp.payment) < 250
        OR EXISTS (
            SELECT 1 FROM erp.product AS p
            WHERE NOT EXISTS (SELECT 1 FROM erp.bom AS b WHERE b.product_id = p.item_id)
        )
        OR EXISTS (
            SELECT 1 FROM erp.material AS m
            WHERE NOT EXISTS (
                SELECT 1 FROM erp.supplier_offer AS o WHERE o.material_id = m.item_id AND o.preferred
            )
        ) THEN
        RAISE EXCEPTION 'M2 schema or seed volumes are incomplete';
    END IF;

    IF EXISTS (
        SELECT dataset FROM (
            SELECT 'sales' AS dataset, ordered_at AS event_time FROM erp.sales_order
            UNION ALL SELECT 'purchase', ordered_at FROM erp.purchase_order
            UNION ALL SELECT 'production', planned_at FROM erp.work_order
            UNION ALL SELECT 'receipt', received_at FROM erp.purchase_receipt
            UNION ALL SELECT 'payment', paid_at FROM erp.payment
            UNION ALL SELECT 'movement', occurred_at FROM erp.stock_movement
        ) AS events
        GROUP BY dataset
        HAVING count(DISTINCT date_trunc('month', event_time AT TIME ZONE 'Europe/Istanbul')) <> 12
            OR min(event_time) < timestamptz '2026-01-01 00:00+03'
            OR max(event_time) >= timestamptz '2027-01-01 00:00+03'
    ) THEN
        RAISE EXCEPTION 'One or more activity datasets do not cover exactly the 2026 calendar months';
    END IF;
    RAISE NOTICE 'PASS: 24 tables, seed minima, eight customer cities and 12 months of 2026 activity';

    IF EXISTS (
        WITH history AS (
            SELECT warehouse_id, item_id,
                   sum(quantity_delta) OVER (PARTITION BY warehouse_id, item_id ORDER BY occurred_at, movement_id)
                       AS running_balance
            FROM erp.stock_movement
        ), ledger AS (
            SELECT warehouse_id, item_id, sum(quantity_delta) AS on_hand
            FROM erp.stock_movement GROUP BY warehouse_id, item_id
        )
        SELECT 1 FROM ledger AS l
        FULL JOIN erp.stock_balance AS b USING (warehouse_id, item_id)
        WHERE l.on_hand IS DISTINCT FROM b.on_hand
        UNION ALL SELECT 1 FROM history WHERE running_balance < 0
        UNION ALL SELECT 1 FROM erp.v_stock_status WHERE available < 0
    ) OR EXISTS (
        SELECT transfer_ref FROM erp.stock_movement WHERE movement_kind = 'TRANSFER'
        GROUP BY transfer_ref
        HAVING count(*) <> 2 OR count(DISTINCT warehouse_id) <> 2
            OR count(DISTINCT item_id) <> 1 OR sum(quantity_delta) <> 0
    ) THEN
        RAISE EXCEPTION 'Stock history, transfers, current balances or reservations are inconsistent';
    END IF;

    IF EXISTS (
        SELECT 1 FROM erp.purchase_order_line AS l
        JOIN erp.purchase_order AS o USING (purchase_order_id)
        LEFT JOIN erp.purchase_receipt AS r USING (po_line_id)
        LEFT JOIN erp.stock_movement AS m USING (receipt_id)
        GROUP BY l.po_line_id, l.quantity, o.status, o.ordered_at
        HAVING coalesce(sum(r.quantity), 0) > l.quantity
            OR (o.status = 'RECEIVED' AND sum(r.quantity) IS DISTINCT FROM l.quantity)
            OR (o.status = 'PARTIAL' AND (
                coalesce(sum(r.quantity), 0) <= 0 OR sum(r.quantity) >= l.quantity
            ))
            OR bool_or(r.receipt_id IS NOT NULL AND (
                r.received_at < o.ordered_at OR m.warehouse_id IS DISTINCT FROM o.warehouse_id
                OR m.item_id IS DISTINCT FROM l.material_id OR m.quantity_delta IS DISTINCT FROM r.quantity
            ))
    ) OR EXISTS (
        WITH expected AS (
            SELECT o.sales_order_id, l.product_id, -sum(l.quantity) AS delta
            FROM erp.sales_order AS o JOIN erp.sales_order_line AS l USING (sales_order_id)
            WHERE o.shipped_at IS NOT NULL GROUP BY o.sales_order_id, l.product_id
        ), actual AS (
            SELECT sales_order_id, item_id AS product_id, sum(quantity_delta) AS delta
            FROM erp.stock_movement WHERE movement_kind = 'ISSUE' GROUP BY sales_order_id, item_id
        )
        SELECT 1 FROM expected AS e FULL JOIN actual AS a USING (sales_order_id, product_id)
        WHERE e.delta IS DISTINCT FROM a.delta
    ) OR EXISTS (
        WITH expected AS (
            SELECT work_order_id, product_id AS item_id, quantity::numeric AS delta
            FROM erp.work_order WHERE status = 'COMPLETED'
            UNION ALL
            SELECT w.work_order_id, b.material_id, -round(b.net_quantity * (1 + b.waste_rate) * w.quantity, 6)
            FROM erp.work_order AS w JOIN erp.bom AS b USING (product_id)
            WHERE w.status = 'COMPLETED'
        ), actual AS (
            SELECT work_order_id, item_id, sum(quantity_delta) AS delta
            FROM erp.stock_movement WHERE work_order_id IS NOT NULL GROUP BY work_order_id, item_id
        )
        SELECT 1 FROM expected AS e FULL JOIN actual AS a USING (work_order_id, item_id)
        WHERE e.delta IS DISTINCT FROM a.delta
    ) THEN
        RAISE EXCEPTION 'Purchase receipts, shipments or production do not reconcile with the ledger';
    END IF;
    RAISE NOTICE 'PASS: historical stock and current balances reconcile with receipts, shipments and production';

    IF EXISTS (
        SELECT 1 FROM erp.sales_order AS o
        LEFT JOIN erp.sales_order_line AS l USING (sales_order_id)
        GROUP BY o.sales_order_id
        HAVING o.total <> coalesce(sum(round(l.quantity * l.unit_price, 2)), 0)
    ) OR EXISTS (
        SELECT 1 FROM erp.sales_order AS o LEFT JOIN erp.invoice AS i USING (sales_order_id)
        WHERE o.shipped_at IS NOT NULL AND (i.invoice_id IS NULL OR i.issued_at < o.shipped_at OR i.net <> o.total)
    ) OR EXISTS (
        SELECT 1 FROM erp.invoice AS i LEFT JOIN erp.invoice_line AS l USING (invoice_id)
        GROUP BY i.invoice_id
        HAVING i.net <> coalesce(sum(round(l.quantity * l.unit_price, 2)), 0)
            OR i.total <> i.net + round(i.net * 0.20, 2)
    ) OR EXISTS (
        SELECT 1 FROM erp.invoice AS i LEFT JOIN erp.payment AS p USING (invoice_id)
        GROUP BY i.invoice_id HAVING sum(p.amount) > i.total OR min(p.paid_at) < i.issued_at
    ) OR EXISTS (
        WITH credit_events AS (
            SELECT customer_id, ordered_at AS happened, total::numeric AS delta
            FROM erp.sales_order WHERE status IN ('CONFIRMED', 'INVOICED')
            UNION ALL
            SELECT o.customer_id, i.issued_at, i.vat
            FROM erp.invoice AS i JOIN erp.sales_order AS o USING (sales_order_id)
            UNION ALL
            SELECT o.customer_id, p.paid_at, -p.amount
            FROM erp.payment AS p JOIN erp.invoice AS i USING (invoice_id)
            JOIN erp.sales_order AS o USING (sales_order_id)
        ), exposure AS (
            SELECT customer_id, sum(delta) OVER (PARTITION BY customer_id ORDER BY happened) AS running_balance
            FROM credit_events
        )
        SELECT 1 FROM exposure AS e JOIN erp.customer AS c USING (customer_id)
        WHERE e.running_balance > c.credit_limit
    ) THEN
        RAISE EXCEPTION 'Order, invoice, payment or credit totals are inconsistent';
    END IF;
    RAISE NOTICE 'PASS: order totals, VAT, payments and historical credit exposure reconcile';

    IF (SELECT count(*) FROM information_schema.views WHERE table_schema = 'erp') <> 5
        OR EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_schema = 'erp' AND table_name = 'v_employee_directory' AND column_name = 'salary'
        ) THEN
        RAISE EXCEPTION 'One or more required views are missing or the employee directory exposes salaries';
    END IF;

    SELECT sales_order_id INTO STRICT draft_key
    FROM erp.v_open_sales_orders WHERE status = 'DRAFT' ORDER BY sales_order_id LIMIT 1;
    UPDATE erp.v_open_sales_orders SET total = total WHERE sales_order_id = draft_key;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Expected a valid update through the open sales orders view';
    END IF;

    BEGIN
        UPDATE erp.v_open_sales_orders SET status = 'CANCELLED' WHERE sales_order_id = draft_key;
        RAISE EXCEPTION 'Open sales orders view allowed a row to leave its filter';
    EXCEPTION WHEN with_check_option_violation THEN
        RAISE NOTICE 'PASS: required views expose the intended data and CHECK OPTION rejected CANCELLED (%).', SQLSTATE;
    END;
END;
$$;

ROLLBACK;
