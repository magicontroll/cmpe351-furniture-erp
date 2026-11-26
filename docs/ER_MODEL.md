# S1 — ER model v1

## Modelling decisions

The conceptual model uses a total, disjoint specialization Item -> Product / Material. One stock ledger and one balance structure cover both. Separate product and material inventory structures would duplicate reservations, movements and reconciliation logic. Subtype PKs are also FKs to Item; a discriminator and deferred subtype consistency enforcement will ensure exactly one correct subtype. Material-only references (BOM, purchasing) target Material; sales/work output references target Product.

Weak entities are SalesOrderLine and PurchaseOrderLine: line_no is a partial key; the owning document participates in their identifying keys. They cannot exist without a parent. InvoiceLine is also weak. The two required attributed M:N relationships are BOM (Product–Material: net_quantity, waste_rate) and SupplierOffer (Supplier–Material: price, lead_time_days, preferred).

Employee supervises Employee recursively. Each employee has zero or one manager (partial), each manager zero or more reports (partial). No direct self-reference or cycle is permitted.

## Entity dictionary

PK denotes primary key, FK a relationship reference, UK an alternate candidate key. Every other field is descriptive or a business value. This is a design, not executed DDL.

| Entity | Attributes |
| --- | --- |
| Department | department_id PK; name UK |
| Employee | employee_id PK; employee_no UK; department_id FK; manager_id FK optional; name; email UK; salary; active |
| Warehouse | warehouse_id PK; code UK; city; address |
| Customer | customer_id PK; customer_no UK; name; city; credit_limit; active |
| CustomerPhone | customer_id PK/FK; phone PK |
| Supplier | supplier_id PK; supplier_no UK; name; city; active |
| Item | item_id PK; code UK; name; item_kind; unit; reorder_point; active |
| Product | item_id PK/FK; list_price |
| Material | item_id PK/FK; description |
| BOM | product_id PK/FK; material_id PK/FK; net_quantity; waste_rate |
| SupplierOffer | supplier_id PK/FK; material_id PK/FK; price; lead_time_days; preferred |
| StockBalance | warehouse_id PK/FK; item_id PK/FK; on_hand |
| SalesOrder | sales_order_id PK; order_no UK; customer_id FK; rep_id FK; warehouse_id FK; ordered_at; status; total; shipped_at optional |
| SalesOrderLine | sales_order_id PK/FK; line_no PK; product_id FK; quantity; unit_price |
| Reservation | sales_order_id PK/FK; line_no PK/FK; warehouse_id FK; product_id FK; quantity; released_at optional |
| PurchaseOrder | purchase_order_id PK; po_no UK; supplier_id FK; warehouse_id FK; ordered_at; status |
| PurchaseOrderLine | po_line_id UK; purchase_order_id PK/FK; line_no PK; material_id FK; quantity; unit_cost |
| PurchaseReceipt | receipt_id PK; po_line_id FK; received_at; quantity |
| WorkOrder | work_order_id PK; work_order_no UK; product_id FK; warehouse_id FK; quantity; status; planned_at; completed_at optional |
| StockMovement | movement_id PK; warehouse_id FK; item_id FK; movement_kind; quantity_delta; occurred_at; created_by FK; sales_order_id FK optional; receipt_id FK optional; work_order_id FK optional; transfer_ref optional; reason |
| Invoice | invoice_id PK; invoice_no UK; sales_order_id FK/UK; issued_at; due_at; net; vat; total |
| InvoiceLine | invoice_id PK/FK; line_no PK; sales_order_id FK; sales_line_no FK; quantity; unit_price |
| Payment | payment_id PK; payment_ref UK; invoice_id FK; paid_at; amount; method |
| AuditLog | audit_id PK; table_name; row_key; old_data; new_data; changed_by; changed_at |

There are 24 entity types. The 15-table requirement is covered without counting SQL roles or enums as tables. The B3 BuyerSupplier/MaterialBuyer decomposition is an independent normalization exercise, not a required operational ERP feature, and is kept in NORMALIZATION.md. Auditing metadata is intentionally not a foreign key to mutable employee names: current_user identifies a database principal.

## Relationships, cardinality and participation

In the table, children per parent is followed by parents per child. A minimum of 1 means total participation and a minimum of 0 means partial participation. In ER.pdf arrows run from parent to child, and each edge label is written as "parents per child / children per parent" (for example, 1..1 / 0..N). Both numbers are placed together along the edge to avoid overlapping labels at crowded entity boxes.

| Parent | Child | Children per parent | Parents per child |
| --- | --- | --- | --- |
| Department | Employee | 0..N | 1..1 |
| Employee(manager) | Employee(report) | 0..N | 0..1 |
| Customer | CustomerPhone | 0..N | 1..1 |
| Item | Product | 0..1 | 1..1 |
| Item | Material | 0..1 | 1..1 |
| Product | BOM | 1..N | 1..1 |
| Material | BOM | 0..N | 1..1 |
| Supplier | SupplierOffer | 0..N | 1..1 |
| Material | SupplierOffer | 0..N | 1..1 |
| Warehouse | StockBalance | 0..N | 1..1 |
| Item | StockBalance | 0..N | 1..1 |
| Customer | SalesOrder | 0..N | 1..1 |
| Employee(rep) | SalesOrder | 0..N | 1..1 |
| Warehouse | SalesOrder | 0..N | 1..1 |
| SalesOrder | SalesOrderLine | 0..N | 1..1 |
| Product | SalesOrderLine | 0..N | 1..1 |
| SalesOrderLine | Reservation | 0..1 | 1..1 |
| Warehouse | Reservation | 0..N | 1..1 |
| Product | Reservation | 0..N | 1..1 |
| Supplier | PurchaseOrder | 0..N | 1..1 |
| Warehouse | PurchaseOrder | 0..N | 1..1 |
| PurchaseOrder | PurchaseOrderLine | 0..N | 1..1 |
| Material | PurchaseOrderLine | 0..N | 1..1 |
| PurchaseOrderLine | PurchaseReceipt | 0..N | 1..1 |
| Product | WorkOrder | 0..N | 1..1 |
| Warehouse | WorkOrder | 0..N | 1..1 |
| Warehouse | StockMovement | 0..N | 1..1 |
| Item | StockMovement | 0..N | 1..1 |
| Employee | StockMovement | 0..N | 1..1 |
| SalesOrder | StockMovement | 0..N | 0..1 |
| PurchaseReceipt | StockMovement | 1..1 | 0..1 |
| WorkOrder | StockMovement | 0..N | 0..1 |
| SalesOrder | Invoice | 0..1 | 1..1 |
| Invoice | InvoiceLine | 1..N | 1..1 |
| SalesOrderLine | InvoiceLine | 0..1 | 1..1 |
| Invoice | Payment | 0..N | 1..1 |

The Item subtype edges are individually optional but jointly total and disjoint. SalesOrder and PurchaseOrder can have zero lines only in DRAFT; confirmation/receipt requires lines. A completed WorkOrder must have its required consumption and one output movement, whereas a planned order has none. Movement source references are conditional: receipt, shipment and production movements require their corresponding source; adjustment/transfer use a reason/transfer reference. InvoiceLine's sales line must belong to Invoice's sales order. Reservation's warehouse/product must match its owning order/line, not merely exist independently.

## Mapping and referential actions (initial B1 support)

- Regular entities map to relations with identifier PKs and UNIQUE business codes.
- Weak lines map to composite PK(owner_id, line_no) with owner FK; deleting only an eligible DRAFT document cascades to its lines. A deletion guard rejects non-DRAFT parent deletion.
- M:N relationships become BOM and SupplierOffer with both endpoint identifiers as PK and relationship values as ordinary attributes.
- Recursive supervision maps to nullable Employee.manager_id -> Employee.employee_id, with RESTRICT and hierarchy validation.
- Specialization maps to Item plus Product and Material with shared PK/FKs, total/disjoint validation, and restricted deletion of referenced items.
- Invoice, history, inventory and master references use ON DELETE RESTRICT; no cascading deletion of posted history. Generated identifiers are immutable, so ON UPDATE NO ACTION is the default. Subtype cleanup can cascade only after a guard permits deletion of an unreferenced Item.
- Natural line keys remain composite. PurchaseOrderLine also has a UNIQUE po_line_id to support the exact required receive_purchase_order_line(po_line_id, quantity) signature. These two keys are both enforced.
- B3's independent decomposition and lost dependency are explained in NORMALIZATION.md; no buyer-assignment feature is added to the operational ERP solely for that exercise.

## Required object names

Tables use snake_case and all twelve required names: erp.customer, supplier, product, material, warehouse, sales_order, sales_order_line, purchase_order, work_order, stock_movement, employee, audit_log. Other dictionary names map directly to snake_case.

Views: v_stock_status, v_open_sales_orders, v_monthly_sales, v_customer_balance, v_employee_directory.

Functions: material_requirements(product_id, quantity), order_total(order_id), customer_open_balance(customer_id).

Procedures: confirm_sales_order(order_id), ship_sales_order(order_id), receive_purchase_order_line(po_line_id, quantity), complete_work_order(work_order_id).

The PDF includes the full relationship diagram and this readable dictionary. Diagram arrows are parent-to-child references, not process flow. Diagram source is generated deterministically from this document.
