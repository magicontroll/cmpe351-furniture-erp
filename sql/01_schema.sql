CREATE SCHEMA erp;

CREATE TYPE erp.item_kind AS ENUM ('PRODUCT', 'MATERIAL');
CREATE TYPE erp.movement_kind AS ENUM (
    'RECEIPT', 'ISSUE', 'TRANSFER', 'ADJUSTMENT', 'PRODUCTION_IN', 'PRODUCTION_OUT'
);
CREATE DOMAIN erp.stock_quantity AS numeric(18, 6)
    CHECK (VALUE <> 'NaN'::numeric);

CREATE TABLE erp.department (
    department_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE erp.employee (
    employee_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_no text NOT NULL UNIQUE,
    department_id bigint NOT NULL REFERENCES erp.department
        ON DELETE RESTRICT ON UPDATE NO ACTION,
    manager_id bigint REFERENCES erp.employee ON DELETE RESTRICT ON UPDATE NO ACTION,
    name text NOT NULL,
    email text NOT NULL UNIQUE,
    salary numeric(14, 2) NOT NULL CHECK (salary > 0 AND salary <> 'NaN'::numeric),
    active boolean NOT NULL DEFAULT true,
    CHECK (manager_id <> employee_id)
);

CREATE TABLE erp.warehouse (
    warehouse_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code text NOT NULL UNIQUE,
    city text NOT NULL,
    address text NOT NULL
);

CREATE TABLE erp.item (
    item_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code text NOT NULL UNIQUE,
    name text NOT NULL,
    item_kind erp.item_kind NOT NULL,
    unit text NOT NULL,
    reorder_point erp.stock_quantity NOT NULL DEFAULT 0 CHECK (reorder_point >= 0),
    active boolean NOT NULL DEFAULT true,
    UNIQUE (item_id, item_kind)
);

-- The fixed discriminator makes a product and a material mutually exclusive.
CREATE TABLE erp.product (
    item_id bigint PRIMARY KEY,
    item_kind erp.item_kind GENERATED ALWAYS AS ('PRODUCT'::erp.item_kind) STORED,
    list_price numeric(14, 2) NOT NULL
        CHECK (list_price > 0 AND list_price <> 'NaN'::numeric),
    FOREIGN KEY (item_id, item_kind) REFERENCES erp.item (item_id, item_kind)
        ON DELETE RESTRICT ON UPDATE NO ACTION
);

CREATE TABLE erp.material (
    item_id bigint PRIMARY KEY,
    item_kind erp.item_kind GENERATED ALWAYS AS ('MATERIAL'::erp.item_kind) STORED,
    description text NOT NULL,
    FOREIGN KEY (item_id, item_kind) REFERENCES erp.item (item_id, item_kind)
        ON DELETE RESTRICT ON UPDATE NO ACTION
);

CREATE TABLE erp.bom (
    product_id bigint NOT NULL REFERENCES erp.product ON DELETE RESTRICT ON UPDATE NO ACTION,
    material_id bigint NOT NULL REFERENCES erp.material ON DELETE RESTRICT ON UPDATE NO ACTION,
    net_quantity erp.stock_quantity NOT NULL CHECK (net_quantity > 0),
    waste_rate numeric(7, 6) NOT NULL DEFAULT 0 CHECK (waste_rate BETWEEN 0 AND 1),
    PRIMARY KEY (product_id, material_id)
);

CREATE TABLE erp.stock_balance (
    warehouse_id bigint NOT NULL REFERENCES erp.warehouse ON DELETE RESTRICT ON UPDATE NO ACTION,
    item_id bigint NOT NULL REFERENCES erp.item ON DELETE RESTRICT ON UPDATE NO ACTION,
    on_hand erp.stock_quantity NOT NULL DEFAULT 0 CHECK (on_hand >= 0),
    PRIMARY KEY (warehouse_id, item_id)
);

CREATE TABLE erp.stock_movement (
    movement_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    warehouse_id bigint NOT NULL REFERENCES erp.warehouse ON DELETE RESTRICT ON UPDATE NO ACTION,
    item_id bigint NOT NULL REFERENCES erp.item ON DELETE RESTRICT ON UPDATE NO ACTION,
    movement_kind erp.movement_kind NOT NULL,
    quantity_delta erp.stock_quantity NOT NULL,
    occurred_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by bigint NOT NULL REFERENCES erp.employee ON DELETE RESTRICT ON UPDATE NO ACTION,
    transfer_ref uuid,
    reason text,
    CONSTRAINT stock_movement_quantity_direction CHECK (
        CASE movement_kind
            WHEN 'RECEIPT' THEN quantity_delta > 0
            WHEN 'ISSUE' THEN quantity_delta < 0
            WHEN 'TRANSFER' THEN quantity_delta <> 0
            WHEN 'ADJUSTMENT' THEN quantity_delta <> 0
            WHEN 'PRODUCTION_IN' THEN quantity_delta > 0
            WHEN 'PRODUCTION_OUT' THEN quantity_delta < 0
        END
    ),
    CONSTRAINT stock_movement_transfer_reference
        CHECK ((movement_kind = 'TRANSFER') = (transfer_ref IS NOT NULL)),
    CONSTRAINT stock_movement_reason CHECK (
        movement_kind NOT IN ('TRANSFER', 'ADJUSTMENT')
        OR (reason IS NOT NULL AND reason ~ '[^[:space:]]')
    )
);
