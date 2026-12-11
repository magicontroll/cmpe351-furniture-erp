BEGIN;

DO $$
DECLARE
    department_key bigint;
    warehouse_key bigint;
    second_warehouse_key bigint;
    employee_key bigint;
    customer_key bigint;
    order_key bigint;
    product_key bigint;
    material_key bigint;
    rejected_constraint text;
BEGIN
    INSERT INTO erp.department (name) VALUES ('Inventory check')
        RETURNING department_id INTO department_key;
    INSERT INTO erp.employee (employee_no, department_id, name, email, salary)
        VALUES ('CHECK-EMP', department_key, 'Inventory Tester', 'inventory@example.test', 30000)
        RETURNING employee_id INTO employee_key;
    INSERT INTO erp.warehouse (code, city, address)
        VALUES ('CHECK-WH', 'Istanbul', 'Test Warehouse') RETURNING warehouse_id INTO warehouse_key;
    INSERT INTO erp.warehouse (code, city, address)
        VALUES ('CHECK-WH-2', 'Ankara', 'Second Test Warehouse')
        RETURNING warehouse_id INTO second_warehouse_key;
    INSERT INTO erp.item (code, name, item_kind, unit)
        VALUES ('CHECK-CHAIR', 'Chair', 'PRODUCT', 'piece') RETURNING item_id INTO product_key;
    INSERT INTO erp.item (code, name, item_kind, unit)
        VALUES ('CHECK-OAK', 'Oak', 'MATERIAL', 'm2') RETURNING item_id INTO material_key;
    INSERT INTO erp.product (item_id, list_price) VALUES (product_key, 1400);
    INSERT INTO erp.material (item_id, description) VALUES (material_key, 'Oak board');
    INSERT INTO erp.bom (product_id, material_id, net_quantity, waste_rate)
        VALUES (product_key, material_key, 1.5, 0.08);

    INSERT INTO erp.customer (customer_no, name, city, credit_limit)
        VALUES ('CHECK-CUSTOMER', 'Test Customer', 'Istanbul', 10000)
        RETURNING customer_id INTO customer_key;
    INSERT INTO erp.sales_order
        (order_no, customer_id, rep_id, warehouse_id, ordered_at, status, total, shipped_at)
        VALUES ('CHECK-ORDER', customer_key, employee_key, warehouse_key,
                '2026-04-01 10:00+03', 'SHIPPED', 2800, '2026-04-02 10:00+03')
        RETURNING sales_order_id INTO order_key;
    INSERT INTO erp.sales_order_line (sales_order_id, line_no, product_id, quantity, unit_price)
        VALUES (order_key, 1, product_key, 2, 1400);
    INSERT INTO erp.stock_movement
        (warehouse_id, item_id, movement_kind, quantity_delta, created_by, occurred_at, reason)
        VALUES (warehouse_key, product_key, 'ADJUSTMENT', 10, employee_key, '2026-04-01 08:00+03', 'Opening count'),
               (second_warehouse_key, product_key, 'ADJUSTMENT', 4, employee_key, '2026-04-01 08:00+03', 'Opening count');
    INSERT INTO erp.stock_movement
        (warehouse_id, item_id, movement_kind, quantity_delta, created_by, occurred_at, sales_order_id)
        VALUES (warehouse_key, product_key, 'ISSUE', -2, employee_key, '2026-04-02 10:00+03', order_key);
    INSERT INTO erp.stock_balance (warehouse_id, item_id, on_hand)
        VALUES (warehouse_key, product_key, 8), (second_warehouse_key, product_key, 4);
    IF (SELECT count(*) FROM erp.stock_balance
        WHERE item_id = product_key AND (warehouse_id, on_hand) IN (
            (warehouse_key, 8), (second_warehouse_key, 4)
        )) <> 2 THEN
        RAISE EXCEPTION 'FAIL: expected two separate quantities for the same item';
    END IF;
    RAISE NOTICE 'PASS: valid BOM and stock movements accepted';
    RAISE NOTICE 'PASS: one item has independent balances at two warehouses';

    BEGIN
        INSERT INTO erp.stock_balance (warehouse_id, item_id, on_hand)
            VALUES (warehouse_key, product_key, 12);
        RAISE EXCEPTION 'FAIL: the same item got a second balance at one warehouse';
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS rejected_constraint = CONSTRAINT_NAME;
        IF rejected_constraint <> 'stock_balance_pkey' THEN
            RAISE;
        END IF;
        RAISE NOTICE 'PASS: % rejected a duplicate warehouse/item pair (SQLSTATE %)',
            rejected_constraint, SQLSTATE;
    END;

    BEGIN
        INSERT INTO erp.bom (product_id, material_id, net_quantity)
            VALUES (product_key, product_key, 1);
        RAISE EXCEPTION 'FAIL: a product was accepted as BOM material';
    EXCEPTION WHEN foreign_key_violation THEN
        GET STACKED DIAGNOSTICS rejected_constraint = CONSTRAINT_NAME;
        IF rejected_constraint <> 'bom_material_id_fkey' THEN
            RAISE;
        END IF;
        RAISE NOTICE 'PASS: % rejected a product as BOM material (SQLSTATE %)',
            rejected_constraint, SQLSTATE;
    END;

    BEGIN
        INSERT INTO erp.stock_movement
            (warehouse_id, item_id, movement_kind, quantity_delta, created_by, sales_order_id)
            VALUES (warehouse_key, product_key, 'ISSUE', 1, employee_key, order_key);
        RAISE EXCEPTION 'FAIL: a positive stock issue was accepted';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS rejected_constraint = CONSTRAINT_NAME;
        IF rejected_constraint <> 'stock_movement_quantity_direction' THEN
            RAISE;
        END IF;
        RAISE NOTICE 'PASS: % rejected a positive stock issue (SQLSTATE %)',
            rejected_constraint, SQLSTATE;
    END;
END;
$$;

ROLLBACK;
