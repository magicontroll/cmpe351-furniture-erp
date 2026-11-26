# S1 — Requirements and assumptions (M1 draft)

## Scope

Çınar Furniture Works operates warehouses in Istanbul, Ankara and Izmir. The database supports purchasing materials, manufacturing furniture, reserving and shipping sales, invoicing, payments and a traceable stock ledger. All application objects will be in `erp`. A web interface is outside the mandatory scope. Confidential salaries require database privileges, not merely UI hiding.

## Actors and tasks

| Actor | Main tasks | Planned role |
| --- | --- | --- |
| Sales clerk | Maintain customers, draft sales, confirm orders, inspect balances | sales_clerk |
| Warehouse clerk | Receive purchase lines, inspect inventory, ship confirmed orders | warehouse_clerk |
| Production planner | Maintain BOMs and plan/complete work orders | production_planner |
| Purchasing officer | Maintain suppliers/offers and prepare purchase orders | procurement access assigned through erp_admin in the seven-role baseline |
| Accountant | Issue invoices, record payments, inspect receivables | accountant |
| HR officer | Maintain employee and salary records | hr_officer |
| Administrator | Manage reference data, operational access and configuration | erp_admin |
| Auditor | Inspect operational data and audit history without changing data; salary scope is unresolved below | auditor |

The story names a purchasing officer but the required seven roles do not contain a purchasing role. This draft retains the seven required roles and documents administrative procurement access rather than silently inventing an eighth required role. Operational purchasing access can be split later if needed.

## Functional requirements

- FR01: Store customers, suppliers, departments, employees, warehouse and item reference data with stable identifiers and unique business codes.
- FR02: Store each product's material quantities and waste rates, and each material's supplier-specific prices, lead times and preferred supplier.
- FR03: Draft, confirm, cancel, ship and invoice sales using valid transitions and immutable historical line prices.
- FR04: Reserve stock on confirmation; prevent insufficient availability and excessive customer exposure, including concurrent confirmations.
- FR05: Receive purchase lines partially without exceeding ordered quantities; complete production atomically using the BOM.
- FR06: Explain every inventory balance with ledger rows, including receipts, shipments, transfers, adjustments and production.
- FR07: Create invoice lines and apply 20% VAT; record partial payments without overpayment.
- FR08: Preserve referenced business data; cascade only when deleting eligible draft documents.
- FR09: Audit price and salary changes with old/new JSON values, database user and timestamp.
- FR10: Provide the required 20 queries, five views, three functions and four procedures under their exact catalog names.
- FR11: Protect balances and salaries with least privilege; test allowed and denied access for all seven roles.
- FR12: Rebuild deterministically from empty in under two minutes, excluding the separate performance dataset.

## Business-rule enforcement plan

These are planned controls, not implemented guarantees. Cross-row checks must lock the relevant parent/balance rows to prevent concurrent transactions passing the same check.

| Rule | Required behavior | Planned enforcement |
| --- | --- | --- |
| BR1 | No negative stock | stock_balance CHECK(on_hand >= 0), ledger application trigger and locked balance rows |
| BR2 | Confirmation reserves all lines only if available | confirm_sales_order; lock order then stock rows in item order; validate all lines; create reservations atomically |
| BR3 | DRAFT→CONFIRMED→SHIPPED→INVOICED; cancel only DRAFT/CONFIRMED | status enum and transition trigger; cancellation releases reservations in the same transaction |
| BR4 | Historical sale prices do not follow list prices | unit_price stored on sales_order_line; default-price trigger; reject modifications after confirmation |
| BR5 | Credit limit must cover exposure plus new order | confirm_sales_order locks customer; unpaid invoices plus confirmed/shipped uninvoiced sales counted once; exclude current order |
| BR6 | Every stock change has ledger evidence | append-only stock_movement; trigger applies signed quantity; direct balance writes denied; reconciliation query |
| BR7 | Production consumes BOM including waste and adds products atomically | complete_work_order locks work order/BOM/balances; checks all material needs; inserts consumption/output movements |
| BR8 | Partial receipts never exceed purchase quantity | receive_purchase_order_line locks purchase line; sum receipts plus requested amount <= ordered quantity |
| BR9 | Invoice net +20% VAT; no overpayment | invoice-line totals with round-to-kuruş VAT; invoice row lock for payment insertion; total check under same lock |
| BR10 | Referenced masters survive; DRAFT deletion removes lines | FK RESTRICT for masters; child CASCADE and parent deletion guard for sales documents |
| BR11 | Audit list price and salary changes | AFTER UPDATE triggers using OLD/NEW jsonb, current_user and now(); application audit writes denied |
| BR12 | Only HR/admin read salaries | employee salary column privileges and v_employee_directory; auditor exception discussed below |

## Explicit design assumptions and specification tension

- A01: Currency is TRY; quantities use exact NUMERIC with up to four decimals, money two decimals. Floating point is not used for financial values.
- A02: A sales order ships from one warehouse, has at least one line before confirmation and ships in full. Partial delivery is required for purchasing, not sales.
- A03: Product/material subtypes are total and disjoint. Every item is exactly one subtype; warehouse balances and movements reference item. BOM material must reference material, never an arbitrary item.
- A04: BOMs are frozen while a linked work order is active; later revisions require an explicit revision design before implementation. Existing production must not consume an unexpectedly changed BOM.
- A05: Multiple sales lines may contain the same product, distinguished by line_no. The legacy B2 exercise instead assumes one row per (order_no, product_code); these are different source models.
- A06: Credit exposure includes confirmed and shipped orders not yet invoiced plus outstanding invoices. Invoicing transfers exposure; it must not count an order twice. Cancellation releases its exposure.
- A07: Production quantities and positive receipt/payment quantities are strictly positive; waste_rate is between 0 and 1 inclusive. Sale/offer prices are positive.
- A08: Invoice net is the sum of snapshot invoice lines; VAT is rounded once per invoice to two decimals. Payments operate against stored invoice gross.
- A09: One preferred offer per material is enforced with a partial unique index; existence of a preferred offer is required before a BOM cost can be treated as complete.
- A10: A shipment has one invoice; payment belongs to one invoice. The final seed invoices every shipped order. References to historical documents use RESTRICT.
- A11: Employee manager is optional for top-level staff; self-management and hierarchy cycles are rejected. Transfers and adjustments require explicit movement reasons and paired transfer entries.
- A12: Historical activity spans 2026. Clock-dependent queries use a documented as-of date so future/last-90-days examples are reproducible.

**Security conflict to resolve before implementation:** general §10 says auditor reads everything; S1 BR12 says only HR and administrators read salaries. The proposed interpretation is to apply the specific salary restriction to auditor too, giving auditor the salary-free directory and all other audit data. Salary audit records also require redaction for this role. This interpretation is not an instructor-approved resolution; confirm it with the lecturer before final security implementation. No claim is made that both literal requirements can simultaneously hold.

## Acceptance targets beyond M1

At least 14 ER entities and 15 implemented tables; three warehouses, six departments, 25 employees, 50 customers in at least eight cities, 12 suppliers, 20 products, 60 materials, a BOM per product, 120 offers, 400 sales/1,200 lines, 100 purchase orders, 60 work orders and 250 payments. All shipped sales invoiced. Ledger reconciles with every business document. Performance data adds 300,000 stock movements separately.
