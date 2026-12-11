CREATE SCHEMA erp;

CREATE TYPE erp.item_kind AS ENUM ('PRODUCT', 'MATERIAL');
CREATE TYPE erp.movement_kind AS ENUM (
    'RECEIPT', 'ISSUE', 'TRANSFER', 'ADJUSTMENT', 'PRODUCTION_IN', 'PRODUCTION_OUT'
);
CREATE DOMAIN erp.stock_quantity AS numeric(18, 6)
    CHECK (VALUE <> 'NaN'::numeric);
CREATE DOMAIN erp.money_amount AS numeric(14, 2)
    CHECK (VALUE >= 0 AND VALUE <> 'NaN'::numeric);
CREATE TYPE erp.sales_status AS ENUM ('DRAFT', 'CONFIRMED', 'SHIPPED', 'INVOICED', 'CANCELLED');
CREATE TYPE erp.purchase_status AS ENUM ('DRAFT', 'OPEN', 'PARTIAL', 'RECEIVED', 'CANCELLED');
CREATE TYPE erp.work_status AS ENUM ('PLANNED', 'COMPLETED', 'CANCELLED');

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

CREATE TABLE erp.customer (
    customer_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_no text NOT NULL UNIQUE,
    name text NOT NULL,
    city text NOT NULL,
    credit_limit erp.money_amount NOT NULL,
    active boolean NOT NULL DEFAULT true
);

CREATE TABLE erp.customer_phone (
    customer_id bigint REFERENCES erp.customer ON DELETE CASCADE ON UPDATE NO ACTION,
    phone text CHECK (phone ~ '[0-9]'),
    PRIMARY KEY (customer_id, phone)
);

CREATE TABLE erp.supplier (
    supplier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    supplier_no text NOT NULL UNIQUE,
    name text NOT NULL,
    city text NOT NULL,
    active boolean NOT NULL DEFAULT true
);

CREATE TABLE erp.supplier_offer (
    supplier_id bigint REFERENCES erp.supplier ON DELETE RESTRICT ON UPDATE NO ACTION,
    material_id bigint REFERENCES erp.material ON DELETE RESTRICT ON UPDATE NO ACTION,
    price erp.money_amount NOT NULL CHECK (price > 0),
    lead_time_days integer NOT NULL CHECK (lead_time_days >= 0),
    preferred boolean NOT NULL DEFAULT false,
    PRIMARY KEY (supplier_id, material_id)
);

CREATE UNIQUE INDEX supplier_offer_one_preferred
    ON erp.supplier_offer (material_id) WHERE preferred;

CREATE TABLE erp.sales_order (
    sales_order_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_no text NOT NULL UNIQUE,
    customer_id bigint NOT NULL REFERENCES erp.customer ON DELETE RESTRICT ON UPDATE NO ACTION,
    rep_id bigint NOT NULL REFERENCES erp.employee ON DELETE RESTRICT ON UPDATE NO ACTION,
    warehouse_id bigint NOT NULL REFERENCES erp.warehouse ON DELETE RESTRICT ON UPDATE NO ACTION,
    ordered_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status erp.sales_status NOT NULL DEFAULT 'DRAFT',
    total erp.money_amount NOT NULL DEFAULT 0,
    shipped_at timestamptz,
    UNIQUE (sales_order_id, warehouse_id),
    CHECK ((status IN ('SHIPPED', 'INVOICED')) = (shipped_at IS NOT NULL)),
    CHECK (shipped_at >= ordered_at)
);

CREATE TABLE erp.sales_order_line (
    sales_order_id bigint REFERENCES erp.sales_order ON DELETE CASCADE ON UPDATE NO ACTION,
    line_no integer CHECK (line_no > 0),
    product_id bigint NOT NULL REFERENCES erp.product ON DELETE RESTRICT ON UPDATE NO ACTION,
    quantity erp.stock_quantity NOT NULL CHECK (quantity > 0),
    unit_price erp.money_amount NOT NULL CHECK (unit_price > 0),
    PRIMARY KEY (sales_order_id, line_no),
    UNIQUE (sales_order_id, line_no, product_id)
);

CREATE TABLE erp.reservation (
    sales_order_id bigint,
    line_no integer,
    warehouse_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity erp.stock_quantity NOT NULL CHECK (quantity > 0),
    released_at timestamptz,
    PRIMARY KEY (sales_order_id, line_no),
    FOREIGN KEY (sales_order_id, line_no, product_id)
        REFERENCES erp.sales_order_line (sales_order_id, line_no, product_id)
        ON DELETE RESTRICT ON UPDATE NO ACTION,
    FOREIGN KEY (sales_order_id, warehouse_id)
        REFERENCES erp.sales_order (sales_order_id, warehouse_id) ON DELETE RESTRICT ON UPDATE NO ACTION,
    FOREIGN KEY (warehouse_id, product_id)
        REFERENCES erp.stock_balance (warehouse_id, item_id) ON DELETE RESTRICT ON UPDATE NO ACTION
);

CREATE TABLE erp.purchase_order (
    purchase_order_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    po_no text NOT NULL UNIQUE,
    supplier_id bigint NOT NULL REFERENCES erp.supplier ON DELETE RESTRICT ON UPDATE NO ACTION,
    warehouse_id bigint NOT NULL REFERENCES erp.warehouse ON DELETE RESTRICT ON UPDATE NO ACTION,
    ordered_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status erp.purchase_status NOT NULL DEFAULT 'DRAFT'
);

CREATE TABLE erp.purchase_order_line (
    purchase_order_id bigint REFERENCES erp.purchase_order ON DELETE CASCADE ON UPDATE NO ACTION,
    line_no integer CHECK (line_no > 0),
    po_line_id bigint GENERATED ALWAYS AS IDENTITY UNIQUE NOT NULL,
    material_id bigint NOT NULL REFERENCES erp.material ON DELETE RESTRICT ON UPDATE NO ACTION,
    quantity erp.stock_quantity NOT NULL CHECK (quantity > 0),
    unit_cost erp.money_amount NOT NULL CHECK (unit_cost > 0),
    PRIMARY KEY (purchase_order_id, line_no)
);

CREATE TABLE erp.purchase_receipt (
    receipt_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    po_line_id bigint NOT NULL REFERENCES erp.purchase_order_line (po_line_id)
        ON DELETE RESTRICT ON UPDATE NO ACTION,
    received_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    quantity erp.stock_quantity NOT NULL CHECK (quantity > 0)
);

CREATE TABLE erp.work_order (
    work_order_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    work_order_no text NOT NULL UNIQUE,
    product_id bigint NOT NULL REFERENCES erp.product ON DELETE RESTRICT ON UPDATE NO ACTION,
    warehouse_id bigint NOT NULL REFERENCES erp.warehouse ON DELETE RESTRICT ON UPDATE NO ACTION,
    quantity erp.stock_quantity NOT NULL CHECK (quantity > 0),
    status erp.work_status NOT NULL DEFAULT 'PLANNED',
    planned_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at timestamptz,
    UNIQUE (work_order_id, warehouse_id),
    CHECK ((status = 'COMPLETED') = (completed_at IS NOT NULL)),
    CHECK (completed_at >= planned_at)
);

ALTER TABLE erp.stock_movement
    ADD COLUMN sales_order_id bigint,
    ADD COLUMN receipt_id bigint UNIQUE REFERENCES erp.purchase_receipt
        ON DELETE RESTRICT ON UPDATE NO ACTION,
    ADD COLUMN work_order_id bigint,
    ADD FOREIGN KEY (sales_order_id, warehouse_id)
        REFERENCES erp.sales_order (sales_order_id, warehouse_id) ON DELETE RESTRICT ON UPDATE NO ACTION,
    ADD FOREIGN KEY (work_order_id, warehouse_id)
        REFERENCES erp.work_order (work_order_id, warehouse_id) ON DELETE RESTRICT ON UPDATE NO ACTION,
    ADD CONSTRAINT stock_movement_source CHECK (
        (movement_kind = 'ISSUE') = (sales_order_id IS NOT NULL)
        AND (movement_kind = 'RECEIPT') = (receipt_id IS NOT NULL)
        AND (movement_kind IN ('PRODUCTION_IN', 'PRODUCTION_OUT')) = (work_order_id IS NOT NULL)
    );

CREATE TABLE erp.invoice (
    invoice_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    invoice_no text NOT NULL UNIQUE,
    sales_order_id bigint NOT NULL UNIQUE REFERENCES erp.sales_order ON DELETE RESTRICT ON UPDATE NO ACTION,
    issued_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    due_at timestamptz NOT NULL,
    net erp.money_amount NOT NULL CHECK (net > 0),
    vat erp.money_amount GENERATED ALWAYS AS (round(net * 0.20, 2)) STORED,
    total erp.money_amount GENERATED ALWAYS AS (net + round(net * 0.20, 2)) STORED,
    UNIQUE (invoice_id, sales_order_id),
    CHECK (due_at >= issued_at)
);

CREATE TABLE erp.invoice_line (
    invoice_id bigint,
    line_no integer CHECK (line_no > 0),
    sales_order_id bigint NOT NULL,
    sales_line_no integer NOT NULL,
    quantity erp.stock_quantity NOT NULL CHECK (quantity > 0),
    unit_price erp.money_amount NOT NULL CHECK (unit_price > 0),
    PRIMARY KEY (invoice_id, line_no),
    UNIQUE (sales_order_id, sales_line_no),
    FOREIGN KEY (invoice_id, sales_order_id)
        REFERENCES erp.invoice (invoice_id, sales_order_id) ON DELETE RESTRICT ON UPDATE NO ACTION,
    FOREIGN KEY (sales_order_id, sales_line_no)
        REFERENCES erp.sales_order_line (sales_order_id, line_no) ON DELETE RESTRICT ON UPDATE NO ACTION
);

CREATE TABLE erp.payment (
    payment_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    payment_ref text NOT NULL UNIQUE,
    invoice_id bigint NOT NULL REFERENCES erp.invoice ON DELETE RESTRICT ON UPDATE NO ACTION,
    paid_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount erp.money_amount NOT NULL CHECK (amount > 0),
    method text NOT NULL CHECK (method IN ('WIRE', 'CARD', 'CASH'))
);

CREATE TABLE erp.audit_log (
    audit_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_name text NOT NULL,
    row_key text NOT NULL,
    old_data jsonb NOT NULL,
    new_data jsonb NOT NULL,
    changed_by name NOT NULL DEFAULT CURRENT_USER,
    changed_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);
