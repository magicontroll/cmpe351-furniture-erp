BEGIN;

DO $$
DECLARE
    department_key bigint;
    warehouse_key bigint;
    employee_key bigint;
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
    INSERT INTO erp.item (code, name, item_kind, unit)
        VALUES ('CHECK-CHAIR', 'Chair', 'PRODUCT', 'piece') RETURNING item_id INTO product_key;
    INSERT INTO erp.item (code, name, item_kind, unit)
        VALUES ('CHECK-OAK', 'Oak', 'MATERIAL', 'm2') RETURNING item_id INTO material_key;
    INSERT INTO erp.product (item_id, list_price) VALUES (product_key, 1400);
    INSERT INTO erp.material (item_id, description) VALUES (material_key, 'Oak board');
    INSERT INTO erp.bom (product_id, material_id, net_quantity, waste_rate)
        VALUES (product_key, material_key, 1.5, 0.08);

    INSERT INTO erp.stock_movement (warehouse_id, item_id, movement_kind, quantity_delta, created_by)
        VALUES (warehouse_key, material_key, 'RECEIPT', 10, employee_key),
               (warehouse_key, material_key, 'ISSUE', -2, employee_key);
    INSERT INTO erp.stock_balance (warehouse_id, item_id, on_hand)
        VALUES (warehouse_key, material_key, 8);
    RAISE NOTICE 'PASS: valid BOM, receipt, issue and stock balance accepted';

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
            (warehouse_id, item_id, movement_kind, quantity_delta, created_by)
            VALUES (warehouse_key, material_key, 'ISSUE', 1, employee_key);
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
