# Project 03 — A PostgreSQL Database for a Real-Life Scenario

Design and build the database of one of five real-life systems, from requirements and an ER diagram to a secured, tested PostgreSQL database with realistic data. Every scenario covers the same course topics: modelling, normalization, keys and constraints, SQL, views and indexes, transactions and concurrency, stored routines and triggers, and security.

- Individual work. This is not a group project: every student builds and submits their own repository.
- Total: 100 points (+ up to 10 bonus, final score capped at 100).
- Milestone 1: 29 November 2026, 23:59 (+03:00)
- Milestone 2: 13 December 2026, 23:59 (+03:00)
- Final submission: 27 December 2026, 23:59 (+03:00)
- Demo / oral check: 28–31 December 2026 (10 minutes, booked slots)

Tools: PostgreSQL 16 or 17 on your own computer, `psql` and/or pgAdmin, Git, GitHub, any ER drawing tool (draw.io, dbdiagram, PlantUML...).

---

## 1. Choose a scenario

Pick one scenario from the catalog at the end of this document. Every scenario has the same structure and difficulty, and all are graded with the same rubric (§14).

| # | Scenario | Schema | In one sentence |
| --- | --- | --- | --- |
| S1 | Furniture ERP | `erp` | A furniture factory's stock, sales, purchasing, production and staff — the factory from the labs, grown into a company. |
| S2 | Quiz & Exam Platform | `exam` | Courses, a question bank, exams in rooms with limited seats, attempts, grading and appeals. |
| S3 | Food Ordering | `food` | A restaurant chain's menu, recipes, ingredient stock, orders, couriers and wallets. |
| S4 | Event Ticketing | `ticket` | Venues, seat maps, performances, bookings, promo codes and check-in. |
| S5 | Scooter Rental | `ride` | A city fleet of scooters and bikes, rides, tariffs, wallets and maintenance. |

Rules:
- Write your scenario on the first line of your `README.md`, e.g. `Scenario: S4 — Event Ticketing.`
- You may switch scenario at any time before the Final. Each milestone is graded on the scenario your repository uses at that tag, and the Final must be complete for the scenario you end with.
- Only the five catalog scenarios are accepted.
- Your scenario's catalog entry gives everything that differs between scenarios: the story, the business rules BR1–BR12, the normalization exercises, the required names, the data volumes, the 20 queries, the views, procedures, triggers, concurrency experiments, roles and scenario bonus features. Everything else in this document applies to every scenario.

---

## 2. Part A — Requirements and ER diagram

- Requirements document: the actors listed in your scenario, the main tasks of each, and any assumptions you add to the scenario.
- Business rules: your database must enforce BR1–BR12 of your scenario. For each rule, the report says *where* it is enforced (key, constraint, trigger, procedure or privilege).
- ER diagram with at least 14 entity types, showing for each: attributes, primary key, relationships with cardinality and participation (total/partial). It must include the modelling cases your scenario names:
  - at least one weak entity,
  - at least two M:N relationships with attributes,
  - at least one recursive relationship,
  - one specialization/generalization decision, modelled one way and justified against the alternative.

---

## 3. Part B — Relational schema and normalization

### B1. ER-to-relational mapping
Map your ER diagram to relations, and state the rule you applied for each weak entity, M:N relationship, recursive relationship and specialization.

### B2. Normalizing the legacy export
Your scenario gives a spreadsheet that the old system used, with its functional dependencies.
1. Explain why the table is not in 1NF and fix it.
2. Find all candidate keys using attribute closures.
3. Decompose step by step to 2NF, 3NF and BCNF; at each step name the dependency that violates the form.
4. Show that the final decomposition is lossless (argument with the common attributes, and an `EXCEPT ALL` check in both directions on sample data) and dependency-preserving.
5. Answer the scenario's extra question about the export.

### B3. A 3NF-but-not-BCNF case
For the relation your scenario gives: write the FDs, find the candidate keys, show that the relation is in 3NF but not BCNF, decompose it to BCNF, and explain which FD is no longer enforceable inside one table and what you would do about it.

### B4. Your own schema
For four of your own tables (including the line/detail table your scenario names), list the FDs and argue that the table is in BCNF.

---

## 4. Part C — Implementation: keys, constraints, integrity

- All objects live in your scenario's schema (not `public`).
- At least 15 tables. Every table has a primary key; every relationship is a foreign key.
- Every candidate key that is not the primary key is declared `UNIQUE`.
- Use `NOT NULL`, `DEFAULT`, and `CHECK` wherever the scenario allows: positive amounts, valid status values, date orders, ranges. Use at least one domain or enum type.
- Choose an `ON DELETE` / `ON UPDATE` action for every foreign key and justify the non-default ones (your scenario's deletion rule).
- Composite primary keys where they are natural (e.g. a line = its document + line number).
- Required names: use exactly the table, view, function, procedure and role names your scenario lists, so that the grading scripts can find your work. Other names are your choice.

---

## 5. Part D — Realistic sample data

Data must cover 12 months of activity (1 January – 31 December 2026), meet your scenario's minimum volumes, and be consistent: ledgers equal current balances, nothing happens before the thing it depends on, totals match their lines, and no business rule is violated.

You may write a generator script (Python, SQL `generate_series`, ...); commit it. Names, cities, prices and dates must look real: no `customer1`, no prices of 0, seasonality is welcome.

Performance data: add one script that generates at least 300,000 extra rows in the large table your scenario names, for the index experiments in Part F. Keep it separate so the main build stays fast.

---

## 6. Part E — SQL queries

Write your scenario's 20 queries in `sql/10_queries.sql`. Above each, a comment states the business question and the expected number of rows on your data. Each query must be a single `SELECT` (CTEs allowed).

---

## 7. Part F — Views, indexes and query optimization

### Views (`sql/04_views.sql`)
- Your scenario's five required views, one of which hides a confidential column.
- At least one updatable view with `WITH CHECK OPTION`, and a demonstration of an update it rejects.

### Indexes and EXPLAIN (`sql/07_indexes.sql`)
- With the performance data loaded, choose three of your queries that are slow. For each, record `EXPLAIN (ANALYZE, BUFFERS)` before and after adding an index, and explain the plan change (sequential scan, index scan, bitmap scan, join method) and the timing.
- Your indexes must include at least: one index on a foreign key used by joins, one composite index (column order justified), one partial index, and one expression index (e.g. `lower(email)`).
- Show one query where PostgreSQL does not use an available index and explain why (selectivity, table size, statistics).
- Run `ANALYZE` before your measurements and say so.

---

## 8. Part G — Transactions, ACID and concurrency

### G1. Atomic business operations
Your scenario's four required procedures each run as one atomic unit. Demonstrate, for at least two of them, that a failure in the middle leaves no partial change.

### G2. Concurrency experiments
Your scenario describes four experiments: a lost update, the same under repeatable read, a deadlock, and a write skew. Each uses two `psql` sessions. Put each session's script in `concurrency/` and document it in the report as a two-column timeline (`Session A | Session B`) with the real output.
1. Lost update: show it under `READ COMMITTED`, then fix it twice: with `SELECT ... FOR UPDATE`, and with a single atomic `UPDATE ... WHERE` that checks the condition.
2. Repeatable read: repeat experiment 1 under `REPEATABLE READ` and explain the serialization error.
3. Deadlock: show PostgreSQL's deadlock error, then remove the deadlock by locking rows in a consistent order.
4. Write skew: show the rule being broken under `READ COMMITTED`, show that `SERIALIZABLE` aborts one transaction, and explain why `REPEATABLE READ` is not enough.

In the report, relate each experiment to A, C, I or D and to the isolation level that prevents the anomaly.

---

## 9. Part H — Functions, procedures and triggers

- Functions (`sql/02_functions.sql`): your scenario's three required functions; the one marked *table function* returns a set of rows.
- Procedures: your scenario's four required procedures. They check every business rule involved and raise exceptions with clear messages that name the object and the numbers involved. Use at least one `SAVEPOINT` or nested `BEGIN ... EXCEPTION` block, and explain it.
- Triggers (`sql/03_triggers.sql`): your scenario's four required triggers. The audit trigger writes old/new values as `jsonb`, `current_user` and `now()`.
- `sql/20_tests.sql`: for every business rule, at least one test that tries to break it and prints `PASS` when the database rejects the change (use `DO` blocks with `EXCEPTION`), plus at least one test of a valid operation. All tests run inside a transaction that is rolled back.

---

## 10. Part I — Roles, permissions and security

- Create your scenario's seven roles as `NOLOGIN` group roles, and two demo login users that are members of the two clerk-like roles your scenario names.
- `REVOKE` default privileges from `PUBLIC` on your schema; grant each role only what its tasks need (least privilege). Write the privilege matrix (role × table/view/routine) in the report.
- Clerk-like roles must not update balance tables directly: they change them only through the procedures. Make the procedures `SECURITY DEFINER` with `SET search_path = <schema>, pg_temp`, and explain why the `search_path` setting matters.
- The confidential data your scenario names is readable only by the roles it lists; others use the hiding view or column-level privileges.
- The `auditor` role can read everything (including the audit log) and change nothing.
- `sql/21_security_tests.sql`: with `SET ROLE`, show for each role at least one allowed and one denied action (`permission denied` is the expected output).

---

## 11. Repository, build and report

```text
README.md           scenario line; how to build, run tests, and run the concurrency scripts
build.sh            creates everything in an EMPTY database with: psql -v ON_ERROR_STOP=1 ...
sql/00_reset.sql    drops only your schema and the project roles
sql/01_schema.sql   02_functions.sql 03_triggers.sql 04_views.sql
sql/05_security.sql 06_seed.sql 07_indexes.sql
sql/10_queries.sql  20_tests.sql 21_security_tests.sql
perf/generate_perf_data.sql
concurrency/        g2_1_session_a.sql, g2_1_session_b.sql, ...
docs/ER.pdf         docs/REPORT.pdf
```

- `build.sh` must rebuild the whole database from empty, without errors, in under 2 minutes (performance data excluded). This is the first thing graded.
- `docs/REPORT.pdf` (10–15 pages): requirements and assumptions, ER diagram, mapping, normalization (Part B), business-rule enforcement table, design decisions, query results summary, EXPLAIN analysis, concurrency timelines, privilege matrix, known limitations, and a short statement of any AI tools you used and for what.
- Demo video (max 8 minutes; unlisted YouTube or Google Drive link, entered in the app and in the README): run `build.sh` on an empty database, run the tests, show two procedures, one concurrency experiment and one denied permission.

---

## 12. Milestones and deliverables

| When | What you submit | Points |
| --- | --- | --- |
| M1 — 29 Nov | Requirements document, ER diagram v1, Part B2 and B3 (normalization) | 2.5 |
| M2 — 13 Dec | Schema with all constraints, sample data, `build.sh`, queries 1–20, views | 2.5 |
| Final — 27 Dec | Functions, procedures, triggers, indexes and EXPLAIN, concurrency, security, tests, report, video, Git tag `v1.0` | rest |

Milestone points are awarded if the milestone is on time and substantially complete. Late milestones earn 0 milestone points but are still graded in the final submission.

### How to submit
Your work lives in your own private GitHub repository. Invite the GitHub user `malibayram` as a collaborator (*Settings → Collaborators*) so your lecturer can read it. Each deadline has its own entry in the classroom app (*M1, M2, Final*). For each one:
1. Push your work and create a Git tag: `m1`, `m2` or `v1.0`.
2. Open the entry in the app, enter the repository URL (`https://github.com/<user>/<repo>`) and the tag, and for *Final* also the demo video link.
3. Press Submit before the deadline. A submitted entry is frozen, and only the tagged commit is graded; commits after the tag are ignored.

The commit history must show steady work.

Oral check: you will explain your design and write or change a small query or constraint live. If you cannot explain or modify your own work, the grade can be reduced, up to 0 for the project.

---

## 13. Minimum requirements

A submission that misses any of these is capped at 50 points:
- `build.sh` builds the database from empty without errors.
- An ER diagram and the Part B2 normalization are submitted.
- At least 12 tables with primary and foreign keys in your scenario's schema.
- Sample data meets at least half of every minimum volume of your scenario.
- At least 15 of the 20 queries run and answer their question.
- At least one procedure and two triggers work.

---

## 14. Evaluation rubric (100 points)

| # | Criterion | Pts | Full marks when... |
| --- | --- | --- | --- |
| A | Requirements & ER diagram | 10 | Actors/tasks/assumptions clear 3; ER complete and correct — cardinality, participation, weak entity, M:N, recursive, specialization 7 |
| B | Mapping & normalization | 11 | Mapping rules 2; legacy table 1NF→BCNF with closures and keys 5; lossless + dependency preservation 2; 3NF-not-BCNF case and own tables 2 |
| C | Keys, constraints, integrity | 11 | PK/FK/UNIQUE for all candidate keys 5; CHECK/NOT NULL/DEFAULT/domain 4; justified referential actions 2 |
| D | Sample data | 6 | Volumes 2; realistic and fully consistent 4 |
| E | SQL queries | 14 | 20 correct queries (0.6 each) 12; readable, idiomatic, row counts documented 2 |
| F | Views, indexes, optimization | 10 | Five views + updatable view with CHECK OPTION 4; four index kinds with before/after EXPLAIN and a correct reading of the plans 6 |
| G | Transactions & concurrency | 12 | Atomic procedures shown to roll back 3; four experiments reproduced, explained and fixed (2.25 each) 9 |
| H | Functions, procedures, triggers | 11 | Functions 3; procedures with clear errors and savepoint 4; four triggers 4 |
| I | Security | 6 | Least-privilege matrix and grants 3; SECURITY DEFINER with safe search_path, confidential-data protection, role tests 3 |
| J | Report, reproducibility, video | 4 | `build.sh` fast and clean 2; report and video complete 2 |
| K | Milestones | 5 | M1 and M2 on time and substantially complete |
| | **Total** | **100** | |

---

## 15. Bonus features (up to +10)

| Feature | Max |
| --- | --- |
| Partitioning your scenario's large table by month, with an EXPLAIN showing partition pruning | +3 |
| Backup and restore: `pg_dump`/`pg_restore` round-trip script and a check that the restored data is identical | +2 |
| A small client program (any language) that calls your procedures with parameterized queries, plus a short note on SQL injection | +2 |
| The scenario bonus features listed in your catalog entry | as listed |

Bonus points are given only for features that work in the demo and do not break the build.

---

# Scenario catalog

## S1 — Furniture ERP (Çınar Furniture Works) · schema `erp`

### Story
Çınar Furniture Works makes chairs, tables and cabinets in one factory and keeps stock in three warehouses (Istanbul, Ankara, Izmir). This is the factory you met in the labs (products, materials, bill of materials, stock), grown into a full company.
- Products are built from materials according to a bill of materials (BOM): net quantity per unit and a waste rate.
- Suppliers sell materials. The same material can be bought from several suppliers, each with its own price and lead time; one of them is the preferred supplier.
- Purchase orders buy materials from a supplier into a warehouse. Goods can arrive in several partial deliveries.
- Customers (companies and individuals) place sales orders taken by a sales representative. Each customer has a credit limit and a city.
- Work orders produce a quantity of a product in a warehouse, consuming materials.
- Shipped sales orders are invoiced; customers pay invoices in one or more payments.
- Employees belong to departments (Sales, Warehouse, Production, Purchasing, Finance, HR) and have a manager. Salaries are confidential.
- Every change in stock is recorded as a stock movement (receipt, issue, transfer, adjustment, production in/out), so stock can always be explained.

Actors: sales clerk, warehouse clerk, production planner, purchasing officer, accountant, HR officer, administrator.

### Business rules

| # | Rule |
| --- | --- |
| BR1 | Stock on hand of an item in a warehouse is never negative. |
| BR2 | A sales order can be confirmed only if every line's quantity is available (on hand − reserved) in the order's warehouse; confirmation reserves the stock. |
| BR3 | Sales order status moves only `DRAFT → CONFIRMED → SHIPPED → INVOICED`; `CANCELLED` is allowed only from `DRAFT` or `CONFIRMED`, and releases reservations. |
| BR4 | An order line stores the unit price at the time of sale. Changing a product's list price later never changes old orders. |
| BR5 | Confirming an order is rejected if the customer's open balance + the order total would exceed the credit limit. |
| BR6 | Every stock change is a row in the stock-movement ledger; current stock always equals the sum of the movements. |
| BR7 | Completing a work order consumes, for each BOM line, `net_quantity × (1 + waste_rate) × quantity` of the material, and adds the products to stock — all or nothing. |
| BR8 | A purchase order line can be received in parts; total received never exceeds the quantity ordered. |
| BR9 | An invoice's total = sum of its lines + 20 % VAT; the sum of payments never exceeds the invoice total. |
| BR10 | A customer, supplier, product or material that is referenced by business documents cannot be deleted; deleting a `DRAFT` order deletes its lines. |
| BR11 | Changes to list prices and salaries are written to an audit log with old value, new value, user and time. |
| BR12 | Only HR and administrators can read salaries. |

### ER modelling cases
- Weak entity: sales order line (and purchase order line).
- M:N with attributes: product–material in the BOM (net quantity, waste rate); supplier–material offers (price, lead time, preferred flag).
- Recursive: employee–manager.
- Specialization: stock is kept for both materials and finished products — a supertype `item` with subtypes, or separate structures.

### Normalization exercises

**B2 — legacy export.** Before this ERP, sales were tracked in one spreadsheet:

```text
legacy_sales(order_no, order_date, customer_no, customer_name, customer_city,
    customer_phones, rep_id, rep_name, product_code, product_name,
    list_price, unit_price, quantity, warehouse_code, warehouse_city)
```

`customer_phones` holds values like `"0212 555 10 10, 0532 555 20 20"`. Functional dependencies:

```text
order_no                -> order_date, customer_no, rep_id, warehouse_code
customer_no             -> customer_name, customer_city, customer_phones
rep_id                  -> rep_name
product_code            -> product_name, list_price
warehouse_code          -> warehouse_city
order_no, product_code  -> unit_price, quantity
```

*Extra question:* explain why `list_price` and `unit_price` are different attributes (link to BR4).

**B3 — 3NF but not BCNF.** `buyer_assignment(material_code, supplier_no, buyer_id)`: *for a given material and supplier there is exactly one buyer, and each buyer works with exactly one supplier.*

**B4 line table:** `sales_order_line`.

### Required names

| Kind | Names |
| --- | --- |
| Tables | `erp.customer`, `erp.supplier`, `erp.product`, `erp.material`, `erp.warehouse`, `erp.sales_order`, `erp.sales_order_line`, `erp.purchase_order`, `erp.work_order`, `erp.stock_movement`, `erp.employee`, `erp.audit_log` |
| Views | `erp.v_stock_status`, `erp.v_open_sales_orders`, `erp.v_monthly_sales`, `erp.v_customer_balance`, `erp.v_employee_directory` |
| Functions | `erp.material_requirements(product_id, quantity)` (*table function: material, required quantity, available quantity*), `erp.order_total(order_id)`, `erp.customer_open_balance(customer_id)` |
| Procedures | `erp.confirm_sales_order(order_id)`, `erp.ship_sales_order(order_id)`, `erp.receive_purchase_order_line(po_line_id, quantity)`, `erp.complete_work_order(work_order_id)` |
| Roles | `erp_admin`, `sales_clerk`, `warehouse_clerk`, `production_planner`, `accountant`, `hr_officer`, `auditor` |

### Minimum volumes

| Data | Minimum |
| --- | --- |
| Warehouses / departments / employees | 3 / 6 / 25 |
| Customers (in ≥ 8 cities) / suppliers | 50 / 12 |
| Products / materials / BOM lines | 20 / 60 / BOM for every product |
| Supplier–material offers | 120 |
| Sales orders / sales order lines | 400 / 1,200 |
| Purchase orders / work orders | 100 / 60 |
| Invoices / payments | every shipped order invoiced / 250 |
| Stock movements | consistent with all documents above |

You may reuse and extend the lab factory data. Performance table: `erp.stock_movement` (≥ 300,000 extra historic rows).

### The 20 queries
1. Every product with its number of BOM lines and the material cost of one unit (preferred-supplier prices, waste included).
2. Materials whose available stock in any warehouse is below their reorder point, with the preferred supplier and its lead time.
3. Customers who have never placed an order — once with `LEFT JOIN ... IS NULL` and once with `NOT EXISTS`.
4. Net sales per month for 2026, with the number of orders and the average order value.
5. The top 3 customers by net sales in each city (a correlated subquery or a window function).
6. Sales representatives whose total net sales exceed the average of all representatives (`HAVING` with a subquery).
7. Products not sold in the last 90 days of the data.
8. Orders whose stored total differs from the sum of their lines (a consistency check — must return 0 rows).
9. For all `PLANNED` work orders together: required quantity per material vs. available stock, showing only shortages.
10. For each material, the cheapest supplier and the price difference to the preferred supplier.
11. Employees with their manager's name and their department's headcount (self-join).
12. Customers whose open balance is above 80 % of their credit limit.
13. Average days from order to shipment per warehouse per quarter.
14. Suppliers that can supply all materials of a given product (relational division with `NOT EXISTS ... NOT EXISTS`).
15. Cities that have customers but no warehouse, and cities that have both (`EXCEPT` and `INTERSECT`).
16. Inventory value per warehouse (on hand × last purchase price), with a grand total row (`ROLLUP` or `UNION ALL`).
17. Percentage of orders shipped within 7 days, per month.
18. ABC classification of materials by consumption value in 2026: A = top 80 % of value, B = next 15 %, C = the rest.
19. Movement history of one material in one warehouse with the running balance after each movement.
20. Payments made after the invoice due date, with days late and the customer's total late amount.

### Views
`v_stock_status` (on hand, reserved, available, below-reorder flag per item and warehouse), `v_open_sales_orders`, `v_monthly_sales`, `v_customer_balance`, and `v_employee_directory` (employee data without salary — the confidential column).

### Procedures and triggers
- Procedures raise messages such as `insufficient stock for material M-014 in IST: need 12.5, available 8`.
- Triggers:
  1. after a `stock_movement` insert, update the current stock table (BR1, BR6);
  2. before a `sales_order` status update, reject invalid transitions (BR3);
  3. on `sales_order_line` insert, fill the unit price from the current list price if not given, and keep the order total up to date (BR4);
  4. audit trigger: price and salary changes are written to `audit_log` (BR11).

### Concurrency experiments
1. Lost update: two sessions read the same stock level and write back `old − quantity`.
2. Repeatable read: experiment 1 under `REPEATABLE READ`.
3. Deadlock: two sessions reserve two products in opposite order.
4. Write skew: two orders for the same customer are confirmed concurrently; together they exceed the credit limit (BR5).

### Security
- Clerk-like roles with demo login users: `sales_clerk`, `warehouse_clerk`.
- Balance tables changed only through procedures: the current stock table and reservations.
- Confidential data (BR12): `employee.salary`, readable only by `hr_officer` and `erp_admin`; others use `v_employee_directory`.

### Scenario bonus features

| Feature | Max |
| --- | --- |
| Row-level security: a sales clerk sees and edits only orders of the customers assigned to them | +3 |
| A materialized view for monthly sales with a documented refresh strategy (e.g. `REFRESH ... CONCURRENTLY`) | +2 |
| Window-function analytics: month-over-month growth and 3-month moving average of sales | +1 |

---

## S2 — Quiz & Exam Platform (Pusula Academy) · schema `exam`

### Story
Pusula Academy is a private vocational academy with three campuses (Istanbul–Kadıköy, Ankara–Çankaya, Izmir–Bornova). It runs courses such as Financial Accounting, Web Programming and Business English, and holds midterm, final, retake and certificate exams in classrooms with a fixed number of seats.
- Departments have instructors; every instructor except the department heads has a coordinator (another instructor). Each course is taught by one instructor.
- Students enrol in courses (enrolment date, status `ACTIVE` / `DROPPED` / `COMPLETED`). Students come from many cities.
- The question bank holds questions on topics, of four types: multiple choice, true/false, numeric and open-ended. A question has a difficulty, default points and an author. Multiple-choice and true/false questions have options (A, B, ...). Revising a question creates a new version; old versions are kept for the exams that used them. Questions are retired, never deleted.
- The answer key of a question version (correct option, expected numeric value with tolerance, or model answer) is confidential.
- An exam belongs to a course and has a kind (`MIDTERM`, `FINAL`, `RETAKE`, `CERTIFICATE`), a duration, a pass mark and total points. Its exam questions are question versions with a position and points.
- An exam is held in one or more sessions, each in a room at a start time. A session's capacity is at most the room's seats, and its free seats are tracked. Every seat change is a row in the seat ledger: the first row opens the session with its capacity, then registrations take seats and cancellations release them.
- Instructors are assigned to sessions as proctors (`CHIEF` or `ASSISTANT`, status `ASSIGNED` / `WITHDRAWN`).
- Students register for a session. Retake and certificate exams cost a fee, copied to the registration and due 3 days before the session; it is paid in one or more payments.
- At the session, a checked-in student makes an attempt and gives an answer for every exam question. When the attempt is submitted, choice and numeric answers are marked automatically; open-ended answers are marked by instructors, possibly in several marking passes. Finalizing a session produces each student's grade for the exam.
- A student can appeal a marked answer within 7 days of finalization; an instructor accepts or rejects it. An accepted appeal lets the instructor add a marking pass to that answer, and the student's grade is recomputed.
- An exam is closed when all of its sessions are finalized.
- The success rate of a question version = total points awarded ÷ total points possible over all its marked answers.

Actors: student, lecturer, registrar clerk, proctor, accountant, administrator.

### Business rules

| # | Rule |
| --- | --- |
| BR1 | The free seats of an exam session are never negative and never more than its capacity. |
| BR2 | A student can register for a session only if it has a free seat, it starts in the future, the student has an `ACTIVE` enrolment in the exam's course and no other active registration for the same exam; registering takes the seat. |
| BR3 | Registration status moves only `REGISTERED → CHECKED_IN → SUBMITTED → GRADED`; `CANCELLED` is allowed only from `REGISTERED` before the session starts, and releases the seat; `ABSENT` is allowed only from `REGISTERED`, when the session is finalized. |
| BR4 | An exam question stores the question version and the points at the time the exam was built. Revising a question or changing its default points later never changes old exams, attempts or grades. |
| BR5 | A proctor can withdraw from a session only if the session keeps at least one `ASSIGNED` proctor for every 40 seats of its capacity (rounded up). |
| BR6 | Every seat change is a row in the seat ledger; the free seats of a session always equal the sum of its ledger rows. |
| BR7 | Finalizing a session sets every `SUBMITTED` registration to `GRADED` with its total score, writes the students' grades for the exam, and sets every `REGISTERED` one to `ABSENT` — all or nothing: if any registration is still `CHECKED_IN` or any answer in the session is unmarked, nothing changes. |
| BR8 | An open-ended answer can be marked in several passes (marker, points, time); the total awarded to an answer never exceeds the exam question's points. |
| BR9 | An exam's total points = sum of its exam questions' points; the sum of payments for a registration never exceeds its fee. |
| BR10 | A student, instructor, course, room or question that is referenced by exams, registrations or answers cannot be deleted; deleting an exam that has no sessions deletes its exam questions. |
| BR11 | Changes to answer keys, awarded points and grades are written to an audit log with old value, new value, user and time. |
| BR12 | Only lecturers and administrators can read answer keys; everyone else sees the exam paper without keys, and keys only for closed exams. |

### ER modelling cases
- Weak entity: answer (identified by its attempt and the exam question's position) and question option (question + label).
- M:N with attributes: exam–question (points, position); instructor–session proctoring (role, status).
- Recursive: instructor–coordinator.
- Specialization: questions of four types — a supertype `question` with one subtype table per type, or one table with type-specific nullable columns and `CHECK`s. Either way, the answer key stays in `exam.answer_key` (BR12).

### Normalization exercises

**B2 — legacy export.** Before this platform, results were kept in one spreadsheet, one row per student, exam and question:

```text
legacy_results(exam_code, exam_date, course_code, course_title,
    student_no, student_name, student_emails, room_code, room_building,
    question_code, question_topic, bank_points, exam_points, awarded_points)
```

`student_emails` holds values like `"ayse.kaya@pusula.example, ayse.k@mail.example"`. Functional dependencies:

```text
exam_code                              -> exam_date, course_code
course_code                            -> course_title
student_no                             -> student_name, student_emails
exam_code, student_no                  -> room_code
room_code                              -> room_building
question_code                          -> question_topic, bank_points
exam_code, question_code               -> exam_points
exam_code, student_no, question_code   -> awarded_points
```

*Extra question:* explain why `bank_points` and `exam_points` are different attributes (link to BR4).

**B3 — 3NF but not BCNF.** `grader_assignment(exam_id, topic_id, grader_id)`: *for a given exam and topic exactly one grader marks the open-ended answers, and each grader is a specialist who marks only one topic.*

**B4 line table:** `answer`.

### Required names

| Kind | Names |
| --- | --- |
| Tables | `exam.student`, `exam.instructor`, `exam.question`, `exam.answer_key`, `exam.exam`, `exam.exam_question`, `exam.exam_session`, `exam.proctor_assignment`, `exam.registration`, `exam.seat_movement`, `exam.answer`, `exam.audit_log` |
| Views | `exam.v_session_occupancy`, `exam.v_upcoming_sessions`, `exam.v_monthly_results`, `exam.v_student_fees`, `exam.v_exam_paper` |
| Functions | `exam.exam_item_analysis(exam_id)` (*table function: position, question code, points, number of answers, average awarded, success rate*), `exam.attempt_score(attempt_id)`, `exam.student_open_fees(student_id)` |
| Procedures | `exam.register_for_session(student_id, session_id)`, `exam.submit_attempt(attempt_id)`, `exam.mark_answer(answer_id, points)`, `exam.finalize_session(session_id)` |
| Roles | `exam_admin`, `lecturer`, `registrar_clerk`, `proctor`, `accountant`, `student_portal`, `auditor` |

### Minimum volumes

| Data | Minimum |
| --- | --- |
| Campuses / rooms / departments / instructors | 3 / 12 / 5 / 30 |
| Students (in ≥ 8 cities) / courses / enrolments | 200 / 15 / 800 |
| Topics / questions (all four types, ≥ 30 with two versions) / options | 30 / 250 / 600 |
| Exams / exam questions | 30 / 300 |
| Exam sessions / proctor assignments | 40 / 70 |
| Registrations / attempts | 600 / 550 |
| Answers | one for every exam question of every attempt |
| Payments / appeals | 100 / 50 |
| Seat ledger | consistent with all sessions, registrations and cancellations above |

Performance table: `exam.answer` (≥ 300,000 extra historic rows).

### The 20 queries
1. Every exam with its number of questions, its total points, and its expected score: Σ (points × success rate of the question version in all earlier marked answers).
2. Question versions whose success rate in any 2026 exam is below 30 %, with the exam and the author's name and email.
3. Students who have never registered for an exam session — once with `LEFT JOIN ... IS NULL` and once with `NOT EXISTS`.
4. Graded attempts per month for 2026, with the average score (as a percentage of the exam's total points) and the pass rate.
5. The top 3 students by average score percentage in each course (a correlated subquery or a window function).
6. Instructors who made more marking passes than the average of all markers (`HAVING` with a subquery).
7. Active questions not used in any exam held in the last 90 days of the data.
8. Exams whose stored total points differ from the sum of their exam questions' points (a consistency check — must return 0 rows).
9. For every upcoming exam: students with an `ACTIVE` enrolment in its course who have not registered yet vs. the free seats of all its upcoming sessions together, showing only exams with a seat shortage.
10. For each question with two or more versions, the version with the highest success rate and the difference to the current version's success rate.
11. Instructors with their coordinator's name and their department's headcount (self-join).
12. Upcoming sessions whose registered students are above 80 % of their capacity.
13. Average days from appeal to decision per department per quarter.
14. Students who have sat all exams of a given course (relational division with `NOT EXISTS ... NOT EXISTS`).
15. Topics that have active questions but appear in no 2026 exam, and topics that appear in both (`EXCEPT` and `INTERSECT`).
16. Fee revenue in 2026 per department and course, with department subtotals and a grand total row (`ROLLUP` or `UNION ALL`).
17. Percentage of appeals decided within 7 days, per month.
18. ABC classification of questions by number of answers in 2026: A = top 80 % of answers, B = next 15 %, C = the rest.
19. Seat-ledger history of one session with the free seats after each movement (running balance).
20. Fee payments made after the registration's due date, with days late and the student's total late amount.

### Views
`v_session_occupancy` (capacity, registered, free seats, assigned and required proctors, understaffed flag per session), `v_upcoming_sessions`, `v_monthly_results`, `v_student_fees` (fee, paid and open amount per student), and `v_exam_paper` (questions and options without the answer key — the confidential data; the key columns are filled only for closed exams).

### Procedures and triggers
- Procedures raise messages such as `session KDK-B204 2026-06-12 09:30 is full: capacity 40, free seats 0` or `answer 5512 over its points: marked 6.5, adding 2.5, max 8`.
- Triggers:
  1. after a `seat_movement` insert, update the session's free seats (BR1, BR6);
  2. before a `registration` status update, reject invalid transitions (BR3);
  3. on `exam_question` insert, fill the points from the question's default points if not given, and keep the exam's total points up to date (BR4, BR9);
  4. audit trigger: answer-key, awarded-points and grade changes are written to `audit_log` (BR11).

### Concurrency experiments
1. Lost update: two registrar clerks read the free seats of the same session (1 left) and write back `old − 1`; both students get the seat.
2. Repeatable read: experiment 1 under `REPEATABLE READ`.
3. Deadlock: two clerks move two students between sessions 7 and 8 in opposite directions; each first takes the seat in the target session, then releases the seat in the source session.
4. Write skew: a 40-seat session (one proctor required) has two assigned proctors; both withdraw concurrently, each seeing the other still assigned (BR5).

### Security
- Clerk-like roles with demo login users: `registrar_clerk`, `proctor`.
- Balance tables changed only through procedures: the session's free seats and the seat ledger.
- Confidential data (BR12): `exam.answer_key`, readable only by `lecturer` and `exam_admin`; others use `v_exam_paper`.

### Scenario bonus features

| Feature | Max |
| --- | --- |
| Row-level security: a lecturer sees and marks only the answers of exams of the courses they teach | +3 |
| Full-text search on question texts (`tsvector`, GIN index, ranked results) | +2 |
| Window-function analytics: each student's score change from their previous exam and a 3-exam moving average | +1 |

---

## S3 — Food Ordering (Lezzet Durağı) · schema `food`

### Story
Lezzet Durağı is a chain of home-cooking and grill restaurants with four branches (Istanbul Kadıköy, Istanbul Beşiktaş, Ankara Çankaya, Izmir Alsancak). Customers order on the chain's website or through its call centre; the food is cooked in the branch and delivered by the chain's own couriers.
- Menu items (soups, grills, pide, desserts, beverages...) belong to categories and are cooked from ingredients according to a recipe: the quantity of each ingredient one portion needs, in the ingredient's unit (kg, l or pcs).
- Some ingredients are prepared in the branch kitchen in prep batches (köfte mix, pide dough, tomato sauce) from other ingredients according to a prep recipe: what one batch needs and how much it yields. They can also be bought ready-made.
- Suppliers sell ingredients. The same ingredient can be bought from several suppliers, each with its own price and lead time; one of them is the preferred supplier.
- Purchase orders buy ingredients from a supplier for a branch. Goods can arrive in several partial deliveries.
- Customers have one or more saved addresses and a prepaid wallet they can top up and pay from; a wallet balance is never negative, and every top-up, payment and refund is a wallet transaction.
- An order is placed at one branch for one of the customer's own addresses, with a promised delivery time. It may use a campaign (e.g. 10 % off a subtotal of 400 TL or more, or free delivery) that is valid for a period and up to a maximum number of uses. An order is paid with one or more payments (card, cash at the door, wallet); refunds are recorded too.
- Couriers work in shifts at a branch and carry orders: a delivery records the courier, the dispatch time and the delivery time. Customers can review a delivered order (1–5 stars).
- Employees (cooks, couriers, cashiers, branch managers) belong to a branch, have a manager and a monthly wage.
- Every change in ingredient stock is recorded as a stock movement (supplier receipt, order usage, prep in/out, waste, count adjustment), so stock can always be explained.

Actors: order clerk (call centre), kitchen clerk, dispatcher, purchasing officer, customer support agent, administrator.

### Business rules

| # | Rule |
| --- | --- |
| BR1 | Stock on hand of an ingredient in a branch is never negative. |
| BR2 | An order can be placed only if, for every ingredient, the total its lines need (recipe quantity × line quantity, added up over all lines) is available (on hand − reserved) in the order's branch; placing reserves it. |
| BR3 | Order status moves only `CART → PLACED → PREPARING → ON_THE_WAY → DELIVERED`; `CANCELLED` is allowed only from `CART` or `PLACED`, and releases reservations. |
| BR4 | An order line stores the unit price at the time of ordering, and the order stores the delivery fee it was charged. Changing a menu price or a branch's delivery fee later never changes old orders. |
| BR5 | A courier carries at most 3 orders at the same time (dispatched, not yet delivered), and only a courier with an open shift at the order's branch can be assigned; a dispatch that breaks either is rejected. |
| BR6 | Every stock change is a row in the stock-movement ledger; current stock always equals the sum of the movements. |
| BR7 | Completing a prep batch of N batches consumes, for each prep-recipe line, `quantity_per_batch × N` of the ingredient, and adds `batch_yield × N` of the prepared ingredient to the branch's stock — all or nothing. |
| BR8 | A purchase order line can be received in parts; total received never exceeds the quantity ordered. |
| BR9 | An order's total = (sum of its lines − campaign discount + delivery fee) × 1.20 (VAT 20 %), rounded to the kuruş; the sum of its payments never exceeds the total, and its refunds never exceed what was paid. |
| BR10 | A customer, supplier, menu item or ingredient that is referenced by business documents cannot be deleted; deleting a `CART` order deletes its lines. |
| BR11 | Changes to menu prices and employee wages are written to an audit log with old value, new value, user and time. |
| BR12 | Only customer support agents and administrators can read customers' phone numbers and e-mail addresses. |

### ER modelling cases
- Weak entity: order line (and customer address).
- M:N with attributes: menu item–ingredient in the recipe (quantity per portion); supplier–ingredient offers (price, lead time, preferred flag).
- Recursive: employee–manager (the prep recipe, an ingredient made of other ingredients, is a second one).
- Specialization: couriers (vehicle type, licence plate) and cooks (kitchen station) are kinds of employee — a supertype `employee` with subtype tables, or one table with nullable columns. Remember that a delivery must point to a courier.

### Normalization exercises

**B2 — legacy export.** Before this system, every branch kept its orders in one spreadsheet:

```text
legacy_orders(order_no, order_time, branch_code, branch_name, customer_no,
    customer_name, customer_phones, delivery_district, delivery_fee,
    courier_id, courier_name, item_code, item_name, menu_price,
    unit_price, quantity)
```

`customer_phones` holds values like `"0216 555 10 10, 0532 555 20 20"`. Functional dependencies:

```text
order_no                       -> order_time, branch_code, customer_no,
                                  delivery_district, courier_id
customer_no                    -> customer_name, customer_phones
branch_code                    -> branch_name
courier_id                     -> courier_name
branch_code, delivery_district -> delivery_fee
item_code                      -> item_name, menu_price
order_no, item_code            -> unit_price, quantity
```

*Extra question:* explain why `menu_price` and `unit_price` are different attributes, and why the new design stores the delivery fee charged on each order instead of looking it up with `branch_code, delivery_district -> delivery_fee` (link to BR4).

**B3 — 3NF but not BCNF.** `zone_courier(district, branch_code, courier_id)`: a district can be served by several branches; *for a given district and branch there is exactly one responsible courier, and each courier works for exactly one branch.*

**B4 line table:** `order_line`.

### Required names

| Kind | Names |
| --- | --- |
| Tables | `food.branch`, `food.employee`, `food.customer`, `food.menu_item`, `food.ingredient`, `food.recipe_line`, `food.customer_order`, `food.order_line`, `food.purchase_order`, `food.prep_batch`, `food.stock_movement`, `food.audit_log` |
| Views | `food.v_stock_status`, `food.v_open_orders`, `food.v_monthly_sales`, `food.v_menu_availability`, `food.v_customer_directory` |
| Functions | `food.order_requirements(order_id)` (*table function: ingredient, required quantity, available quantity in the order's branch*), `food.order_total(order_id)`, `food.portions_available(menu_item_id, branch_id)` |
| Procedures | `food.place_order(order_id)`, `food.dispatch_order(order_id, courier_id)`, `food.receive_purchase_order_line(po_line_id, quantity)`, `food.complete_prep_batch(batch_id)` |
| Roles | `food_admin`, `order_clerk`, `kitchen_clerk`, `dispatcher`, `purchasing_officer`, `support_agent`, `auditor` |

### Minimum volumes

| Data | Minimum |
| --- | --- |
| Branches / employees (≥ 12 couriers) | 4 / 40 |
| Customers / addresses (in ≥ 8 cities) / suppliers | 120 / 180 / 12 |
| Categories / menu items / ingredients (≥ 5 prepared) | 6 / 30 / 60 |
| Recipe lines / prep recipe lines | a recipe for every menu item / a prep recipe for every prepared ingredient |
| Supplier–ingredient offers | 120 |
| Orders / order lines | 400 / 1,200 |
| Purchase orders / prep batches | 100 / 60 |
| Campaigns / courier shifts | 6 / 300 |
| Payments / wallet transactions / reviews | every delivered order fully paid / 200 / 150 |
| Stock movements | consistent with all documents above |

Orders are delivered only within the city of their branch; customers in other cities may register and save addresses but cannot order yet. Performance table: `food.stock_movement` (≥ 300,000 extra historic rows) — every delivered order writes one usage row per ingredient, so it is the chain's largest table.

### The 20 queries
1. Every menu item with its number of recipe lines, its food cost per portion (preferred-supplier prices) and that cost as a percentage of its menu price.
2. Ingredients whose available stock in any branch is below their reorder level, with the branch, the preferred supplier and its lead time.
3. Customers who have never placed an order (orders still in `CART` do not count) — once with `LEFT JOIN ... IS NULL` and once with `NOT EXISTS`.
4. Net sales per month for 2026, with the number of delivered orders and the average basket value.
5. The top 3 menu items by quantity sold in each branch (a correlated subquery or a window function).
6. Couriers whose average review rating is above the average rating of all reviews (`HAVING` with a subquery).
7. Ingredients that have stock on hand in a branch but no usage there in the last 90 days of the data (dead stock that may spoil).
8. Orders whose stored total differs from the total recomputed from their lines, discount, delivery fee and VAT (a consistency check — must return 0 rows).
9. For all `PLANNED` prep batches together: required quantity per ingredient and branch vs. available stock, showing only shortages.
10. For each ingredient, the cheapest supplier and the price difference to the preferred supplier.
11. Employees with their manager's name and their branch's headcount (self-join).
12. Campaigns that have used more than 80 % of their maximum number of uses, with the number of uses left.
13. Average minutes from placing to delivery per branch per quarter.
14. Suppliers that can supply all ingredients of a given menu item (relational division with `NOT EXISTS ... NOT EXISTS`).
15. Cities that have customer addresses but no branch, and cities that have both (`EXCEPT` and `INTERSECT`).
16. Ingredient stock value per branch (on hand × last purchase price), with a grand total row (`ROLLUP` or `UNION ALL`).
17. Percentage of delivered orders delivered within 30 minutes of being placed, per month.
18. ABC classification of ingredients by consumption value in 2026: A = top 80 % of value, B = next 15 %, C = the rest.
19. Wallet history of one customer with the running balance after each transaction.
20. Orders delivered after their promised time, with minutes late and the courier's total number of late deliveries.

### Views
`v_stock_status` (on hand, reserved, available, below-reorder flag per ingredient and branch), `v_open_orders` (placed but not yet delivered, with their age in minutes), `v_monthly_sales` (per branch and month), `v_menu_availability` (per branch and active menu item, the portions that can still be made, from `portions_available`), and `v_customer_directory` (customer data without e-mail and with the phone masked to its last four digits — the confidential columns).

### Procedures and triggers
- Procedures raise messages such as `insufficient stock for ingredient MOZZARELLA in KDK: need 1.200 kg, available 0.850 kg` or `courier C-07 already carries 3 orders`. `place_order` also rejects a campaign that is expired, used up, or whose minimum subtotal is not reached.
- Triggers:
  1. after a `stock_movement` insert, update the current stock table (BR1, BR6);
  2. before a `customer_order` status update, reject invalid transitions (BR3);
  3. on `order_line` insert, fill the unit price from the current menu price if not given, and keep the order's subtotal and total up to date (BR4, BR9);
  4. audit trigger: menu price and wage changes are written to `audit_log` (BR11).

### Concurrency experiments
1. Lost update: two payments from the same wallet at the same moment (the customer's phone and the call centre): both sessions read the balance and write back `old − amount`.
2. Repeatable read: experiment 1 under `REPEATABLE READ`.
3. Deadlock: two orders in the same branch are placed concurrently; one reserves mozzarella then flour, the other flour then mozzarella.
4. Write skew: two dispatchers assign two different orders to a courier who already carries 2; both count 2 and both succeed, so the courier carries 4 (BR5). Use two orders with no ingredient in common, so that their stock rows do not collide.

### Security
- Clerk-like roles with demo login users: `order_clerk`, `kitchen_clerk`.
- Balance tables changed only through procedures: the current stock table and reservations.
- Confidential data (BR12): `customer.phone` and `customer.email`, readable only by `support_agent` and `food_admin`; others use `v_customer_directory`.

### Scenario bonus features

| Feature | Max |
| --- | --- |
| Row-level security: branch staff see and change only their own branch's orders, stock and prep batches | +3 |
| Fuzzy menu search with `pg_trgm` and a GIN index (e.g. `lahmacn` finds *Lahmacun*), with an EXPLAIN showing the index is used | +2 |
| Window-function analytics: the busiest hour of each weekday per branch, and a 7-day moving average of orders | +1 |

---

## S4 — Event Ticketing (Ladin Tickets) · schema `ticket`

### Story
Ladin Tickets sells tickets for concerts, theatre plays and film screenings at its own and partner venues in six cities (Istanbul, Ankara, Izmir, Bursa, Antalya, Eskişehir), online and at box offices.
- A venue has one or more halls. A hall's seats are grouped in sections (Stalls, Balcony, Box...); a seat is identified within its section by row and number. Every section belongs to a ticket category (VIP, CAT1, CAT2, CAT3).
- Organizers (production companies, concert promoters, film distributors) put on events under a contract with Ladin: a commission rate on ticket sales and a yearly contract fee. Contract terms are confidential.
- An event has many performances, each in one hall with a start and an end time. Every performance has a price list: one price for each ticket category used in its hall.
- For every performance the database knows the current status of each seat (`AVAILABLE`, `HELD`, `SOLD`, `BLOCKED`) and the number of seats still available. Every status change is recorded in the seat status history (hold, sale, release, block), so the seat map can always be explained.
- Customers book online or at a box office, where a box-office clerk records the sale. A booking is for one performance; it starts as a 10-minute hold and is then confirmed. Each booking line is one ticket for one seat.
- Promo codes give a percentage discount on a booking. Each code has a validity period and a maximum number of redemptions.
- Customers pay a booking in one or more payments (card, cash, gift voucher). Cancelled bookings get refunds, possibly in several parts. Every booking also pays a service fee per ticket.
- Door staff check tickets in at the entrance; each ticket can be checked in once.
- Staff work at a venue or at the head office and have a supervisor. For each performance, ushers are assigned to sections.

Actors: box-office clerk, door staff, event planner, finance officer, marketing officer, administrator.

### Business rules

| # | Rule |
| --- | --- |
| BR1 | A seat has exactly one current status per performance, so it is never held or sold twice for the same performance; a performance's `seats_remaining` is never negative. |
| BR2 | A booking can be confirmed only if it has at least one line, its hold is not older than 10 minutes, and every line's seat is currently `HELD` by this booking; confirmation turns all its seats `SOLD`. |
| BR3 | Booking status moves only `HELD → CONFIRMED → CHECKED_IN`; `EXPIRED` is allowed only from `HELD`, `CANCELLED` only from `HELD` or `CONFIRMED`, and both release the booking's seats. A ticket is checked in at most once, only for a `CONFIRMED` or `CHECKED_IN` booking; the first check-in moves the booking to `CHECKED_IN`. |
| BR4 | A booking line stores the ticket price at the time of booking. Changing a performance's price list later never changes existing bookings. |
| BR5 | A promo code can be redeemed only within its validity period and at most `max_redemptions` times in total, counted over its redemption rows; a booking uses at most one promo code. |
| BR6 | Every seat status change is a row in the seat status history; the current status of each seat of a performance always equals the result of its latest history row, and `seats_remaining` equals the number of its `AVAILABLE` seats. |
| BR7 | Moving a confirmed booking to another performance of the same event takes, for every line, a new seat in the same ticket category: all new seats become `SOLD` and all old seats `AVAILABLE` — all or nothing. Line prices do not change. |
| BR8 | A booking can be refunded in several parts; the total refunded never exceeds the total paid. |
| BR9 | A booking's total = (sum of line prices − promo discount + service fee of 10.00 TRY per ticket) + 20 % VAT on that amount; the sum of payments never exceeds the total. |
| BR10 | A venue, hall, seat, event, customer or promo code that is referenced by performances or bookings cannot be deleted; deleting a performance that has no bookings deletes its price list, seat statuses and seat history. |
| BR11 | Changes to price-list prices and to organizers' contract terms are written to an audit log with old value, new value, user and time. |
| BR12 | Only finance officers and administrators can read organizers' contract terms (commission rate, contract fee). |

### ER modelling cases
- Weak entity: booking line (and seat, identified within its section by row and number).
- M:N with attributes: performance–ticket category in the price list (price); staff–performance usher assignments (section).
- Recursive: staff–supervisor.
- Specialization: events are concerts (artist, genre), theatre plays (playwright, director, age limit) or film screenings (film title, language, subtitled flag) — a supertype `event` with subtypes, or one table with nullable columns.

### Normalization exercises

**B2 — legacy export.** Before this system, box-office sales were kept in one spreadsheet, one row per order line:

```text
legacy_sales(order_no, order_date, customer_email, customer_name, customer_city,
    performance_code, performance_start, event_code, event_title,
    organizer_name, hall_code, venue_city, seats, category_code,
    list_price, paid_price)
```

`seats` holds values like `"PAR-C12, PAR-C13, PAR-C14"`. After the 1NF step, each row holds one seat in `seat_code`. In the old system every category had one fixed price for the whole season. Functional dependencies:

```text
order_no             -> order_date, customer_email, performance_code
customer_email       -> customer_name, customer_city
performance_code     -> performance_start, event_code, hall_code
event_code           -> event_title, organizer_name
hall_code            -> venue_city
category_code        -> list_price
order_no, seat_code  -> category_code, paid_price
```

The old system also kept cancelled orders, so the same seat of the same performance can appear in several rows.

*Extra question:* explain why `category_code -> list_price` no longer holds in your schema (price lists per performance), and why `paid_price` must still be stored on every ticket even though prices can be looked up (link to BR4 and BR5).

**B3 — 3NF but not BCNF.** `usher_assignment(performance_code, section_code, usher_id)`: *for a given performance and section there is exactly one usher, and each usher always works in the same section.*

**B4 line table:** `booking_line`.

### Required names

| Kind | Names |
| --- | --- |
| Tables | `ticket.organizer`, `ticket.customer`, `ticket.venue`, `ticket.seat`, `ticket.event`, `ticket.performance`, `ticket.booking`, `ticket.booking_line`, `ticket.promo_code`, `ticket.seat_status_history`, `ticket.staff`, `ticket.audit_log` |
| Views | `ticket.v_seat_availability`, `ticket.v_open_bookings`, `ticket.v_monthly_sales`, `ticket.v_booking_balance`, `ticket.v_organizer_directory` |
| Functions | `ticket.seat_map(performance_id)` (*table function: seat label, section, category, price, status*), `ticket.booking_total(booking_id)`, `ticket.promo_uses_left(promo_code_id)` |
| Procedures | `ticket.hold_seats(booking_id, seat_ids)`, `ticket.confirm_booking(booking_id)`, `ticket.check_in_ticket(booking_id, line_no, gate)`, `ticket.move_booking(booking_id, new_performance_id, new_seat_ids)` |
| Roles | `ticket_admin`, `box_office_clerk`, `door_staff`, `event_planner`, `finance_officer`, `marketing_officer`, `auditor` |

`seat_ids` and `new_seat_ids` are `integer[]`; in `move_booking`, `new_seat_ids[i]` is the new seat of line `i`.

### Minimum volumes

| Data | Minimum |
| --- | --- |
| Venues (in ≥ 4 cities) / halls / seats | 6 / 12 / 2,500 |
| Ticket categories / organizers | 4 / 10 |
| Events (all three kinds) / performances | 40 / 120 |
| Price-list rows | every category used in the hall, for every performance |
| Customers (in ≥ 8 cities) / staff | 300 / 30 |
| Bookings / booking lines | 400 / 1,200 |
| Payments / refunds | 350 / 30 |
| Promo codes / redemptions | 10 / 80 |
| Check-ins / usher assignments | 600 / 150 |
| Seat statuses and history | consistent with all bookings above; at least 3 performances ≥ 90 % sold |

Performance table: `ticket.seat_status_history` (≥ 300,000 extra historic rows).

### The 20 queries
1. Every event with its number of performances, tickets sold and ticket revenue (`CONFIRMED` and `CHECKED_IN` bookings only).
2. Performances whose remaining seats are below 10 % of their hall's capacity, with the event, the venue's city and the organizer.
3. Customers who have never had a confirmed booking — once with `LEFT JOIN ... IS NULL` and once with `NOT EXISTS`.
4. Net ticket sales per month for 2026, with the number of confirmed bookings and the average booking value.
5. The top 3 events by tickets sold in each city (a correlated subquery or a window function).
6. Box-office clerks whose total sales exceed the average of all box-office clerks (`HAVING` with a subquery).
7. Events with no ticket sold in the last 90 days of the data.
8. Bookings whose stored total differs from the total computed from their lines, discount, fee and VAT (a consistency check — must return 0 rows).
9. For all performances in December 2026: the number of sections with at least one sold seat vs. the number of sections with an assigned usher, showing only performances that are short of ushers.
10. For each event and ticket category, the cheapest price over all its performances and the difference to the price at the event's first performance (premiere).
11. Staff with their supervisor's name and their venue's headcount (self-join).
12. Promo codes that have used more than 80 % of their maximum redemptions.
13. Average number of days from booking to performance per event kind (concert, theatre, cinema) per quarter.
14. Ushers who have been assigned to every section of a given hall (relational division with `NOT EXISTS ... NOT EXISTS`).
15. Cities that have customers but no venue, and cities that have both (`EXCEPT` and `INTERSECT`).
16. Ticket revenue per venue and hall, with a grand total row (`ROLLUP` or `UNION ALL`).
17. Percentage of tickets sold within the last 7 days before their performance, per month.
18. ABC classification of events by ticket revenue in 2026: A = top 80 % of revenue, B = next 15 %, C = the rest.
19. Seat status history of one performance in time order, with the running number of available seats after each change.
20. Tickets checked in after their performance started, with minutes late and each customer's total number of late arrivals.

### Views
`v_seat_availability` (capacity, held, sold, blocked, available and an almost-sold-out flag at ≥ 90 % per performance), `v_open_bookings` (`HELD` and `CONFIRMED` bookings of performances that have not started), `v_monthly_sales`, `v_booking_balance` (total, paid, refunded and outstanding per booking), and `v_organizer_directory` (organizer data without commission rate and contract fee — the confidential columns).

### Procedures and triggers
- Procedures raise messages such as `seat PAR-C12 of performance 1042 is SOLD to booking 5531, cannot hold it for booking 5602`.
- Triggers:
  1. after a `seat_status_history` insert, update the seat's current status and the performance's `seats_remaining`; reject a change that is not allowed from the seat's current status (BR1, BR6);
  2. before a `booking` status update, reject invalid transitions (BR3);
  3. on `booking_line` insert, fill the ticket price from the performance's price list if not given, and keep the booking total up to date (BR4, BR9);
  4. audit trigger: price-list and contract-term changes are written to `audit_log` (BR11).

### Concurrency experiments
1. Lost update: two box-office sessions read the same performance's `seats_remaining` and write back `old − number of seats`.
2. Repeatable read: experiment 1 under `REPEATABLE READ`.
3. Deadlock: two sessions hold the same two seats of one performance for different bookings, locking the seat rows in opposite order.
4. Write skew: two bookings redeem the same promo code concurrently when only one redemption is left; each counts the existing redemption rows, sees one left, and inserts its own row (BR5). Count the redemptions from their rows; a counter column on the promo code would turn this into a lost update.

### Security
- Clerk-like roles with demo login users: `box_office_clerk`, `door_staff`.
- Balance tables changed only through procedures: the current seat status table and `performance.seats_remaining`.
- Confidential data (BR12): `organizer.commission_rate` and `organizer.contract_fee`, readable only by `finance_officer` and `ticket_admin`; others use `v_organizer_directory`.

### Scenario bonus features

| Feature | Max |
| --- | --- |
| Row-level security: door staff see and check in only bookings for performances at their own venue | +3 |
| An exclusion constraint (`btree_gist`) so that two performances in the same hall never overlap in time, including a 30-minute changeover | +2 |
| Window-function analytics: daily tickets sold per event with a 7-day moving average and the cumulative share of capacity sold | +1 |

---

## S5 — Scooter Rental (Kanat Mobility) · schema `ride`

### Story
Kanat Mobility rents electric scooters, electric bikes and pedal bikes by the minute in three cities (İzmir, Antalya, Eskişehir).
- Each city is divided into zones; each zone has numbered parking spots and a target number of vehicles for the morning peak. A ride must end on a free parking spot.
- Every vehicle belongs to a vehicle model (type, minimum battery to start a ride, battery drain per minute). Electric vehicles have a battery level; pedal bikes do not.
- Riders register with their national ID number (confidential) and have exactly one prepaid wallet. They top it up with card payments.
- Tariffs set the unlock fee and the minute price per city and vehicle type. Prices change a few times a year; every past price period is kept in the tariff history.
- A ride is reserved, started, ended and paid. While it is active, the vehicle sends GPS pings every 30 seconds, stored as ride events. Promo campaigns give a discount on a ride, within the campaign's budget.
- Every change of a wallet is a row in the wallet ledger (top-up, ride charge, refund, adjustment), so a balance can always be explained. Riders who complain can get partial refunds.
- Staff belong to teams (Field Operations, Workshop, Rider Support, Finance, HR) and have a supervisor. Field operators swap batteries and move vehicles between zones (rebalancing). Technicians handle maintenance tickets, which record the spare parts used; spare parts are bought from suppliers, each with its own price and lead time, one of them preferred.

Actors: rider (through the rental system), support agent, fleet operator, technician, finance officer, HR officer, administrator.

### Business rules

| # | Rule |
| --- | --- |
| BR1 | A wallet's balance is never negative. |
| BR2 | A ride can be started only if its vehicle is `AVAILABLE` and held by no other ride, an electric vehicle's battery is at least its model's minimum start level, and the rider's wallet balance is at least ₺50 with no unpaid ride; starting marks the vehicle `IN_USE`. |
| BR3 | Ride status moves only `RESERVED → ACTIVE → ENDED → PAID`; `CANCELLED` is allowed only from `RESERVED`; a reservation can be started only within 5 minutes of `reserved_at`. |
| BR4 | A ride stores the unlock fee and minute price in force when it was reserved. Changing a tariff later never changes old rides. |
| BR5 | A vehicle can be moved out of a zone by rebalancing only if at least 2 other vehicles stay `AVAILABLE` in that zone. |
| BR6 | Every wallet change is a row in the wallet ledger; a wallet's balance always equals the sum of its ledger entries, and every top-up refers to a successful card payment of the same amount. |
| BR7 | Ending a ride sets the end time, computes the billed minutes and the charge, writes the `END` ride event, parks the vehicle as `AVAILABLE` on a free spot in the ride's city, and lowers an electric vehicle's battery by `drain per minute × billed minutes` — all or nothing. |
| BR8 | A paid ride can be refunded in several partial refunds; the total refunded never exceeds the amount charged. |
| BR9 | A ride's net charge = unlock fee + minute price × billed minutes − promo discount, where billed minutes = started minutes (at least 1) and the discount never exceeds the minute part; gross = net + 20 % VAT, rounded to the kuruş. Paying writes one ride-charge ledger entry equal to the gross. |
| BR10 | A rider, vehicle, vehicle model, zone or spare part that is referenced by rides or maintenance tickets cannot be deleted; only an `OPEN` maintenance ticket can be deleted, and deleting it deletes its parts lines. |
| BR11 | Changes to tariff prices and staff wages are written to an audit log with old value, new value, user and time. |
| BR12 | Only support agents and administrators can read riders' national ID numbers. |

### ER modelling cases
- Weak entity: ride event (a ride + a sequence number), and parking spot (a zone + a spot number).
- M:N with attributes: maintenance ticket–spare part (quantity, unit cost); supplier–spare part offers (price, lead time, preferred flag).
- Recursive: staff–supervisor.
- Specialization: electric vehicles have battery data and pedal bikes do not — a supertype `vehicle` with subtype tables, or one table with nullable battery columns and a `CHECK`.

### Normalization exercises

**B2 — legacy export.** Before this system, rides were tracked in one spreadsheet. The old system let a rider unlock up to three vehicles at once for friends (a *group ride*), and every vehicle of a ride was one row:

```text
legacy_rides(ride_no, ride_date, rider_no, rider_name, rider_phones,
    start_zone_code, zone_name, city, vehicle_code, model_code,
    model_name, vehicle_type, tariff_code, current_minute_price,
    minute_price, minutes)
```

`rider_phones` holds values like `"0532 555 10 10, 0232 555 20 20"`. Functional dependencies:

```text
ride_no                -> ride_date, rider_no, start_zone_code
rider_no               -> rider_name, rider_phones
start_zone_code        -> zone_name, city
vehicle_code           -> model_code
model_code             -> model_name, vehicle_type
tariff_code            -> current_minute_price
ride_no, vehicle_code  -> tariff_code, minute_price, minutes
```

*Extra question:* explain why `current_minute_price` and `minute_price` are different attributes (link to BR4).

**B3 — 3NF but not BCNF.** `technician_assignment(zone_code, model_code, technician_id)`: *for a given zone and vehicle model there is exactly one responsible technician, and each technician specialises in exactly one vehicle model (but may cover several zones).*

**B4 line table:** `ride_event`.

### Required names

| Kind | Names |
| --- | --- |
| Tables | `ride.zone`, `ride.vehicle_model`, `ride.vehicle`, `ride.rider`, `ride.wallet`, `ride.wallet_ledger`, `ride.tariff`, `ride.ride`, `ride.ride_event`, `ride.maintenance_ticket`, `ride.staff`, `ride.audit_log` |
| Views | `ride.v_fleet_status`, `ride.v_open_rides`, `ride.v_monthly_revenue`, `ride.v_wallet_balance`, `ride.v_rider_directory` |
| Functions | `ride.zone_availability(city_id)` (*table function: zone, target vehicles, available vehicles, vehicles below minimum battery, free spots*), `ride.ride_charge(ride_id)`, `ride.ledger_balance(wallet_id)` |
| Procedures | `ride.start_ride(ride_id)`, `ride.end_ride(ride_id, end_spot_id)`, `ride.pay_ride(ride_id)`, `ride.rebalance_vehicles(vehicle_ids, target_zone_id)` |
| Roles | `ride_admin`, `support_agent`, `fleet_operator`, `technician`, `finance_officer`, `hr_officer`, `auditor` |

### Minimum volumes

| Data | Minimum |
| --- | --- |
| Cities / zones / parking spots | 3 / 24 / 360 |
| Teams / staff | 5 / 30 |
| Vehicle models / vehicles | 6 / 240 (every type in every city) |
| Riders (in all 3 cities) / wallets | 400 / one per rider |
| Tariffs | one per city and vehicle type, each with ≥ 2 price changes in 2026 |
| Rides / ride events | 4,000 / 20,000 |
| Card payments / promo campaigns | 1,500 / 6 (used on ≥ 300 rides) |
| Spare parts / suppliers / supplier–part offers | 40 / 8 / 80 |
| Maintenance tickets / ticket parts lines / battery swaps | 150 / 250 / 1,200 |
| Wallet ledger | consistent with all payments, rides and refunds above |

Performance table: `ride.ride_event` (≥ 300,000 extra historic rows).

### The 20 queries
1. Every vehicle model with its number of vehicles, its number of paid rides in 2026 and its average gross charge per paid ride.
2. Electric vehicles whose battery is below their model's minimum start level, with their zone, parking spot and the time of their last battery swap.
3. Riders who have never taken a ride — once with `LEFT JOIN ... IS NULL` and once with `NOT EXISTS`.
4. Net ride revenue per month for 2026, with the number of paid rides and the average ride value.
5. The top 3 riders by net spending in each city (a correlated subquery or a window function).
6. Zones whose total net ride revenue (rides started there) exceeds the average of all zones (`HAVING` with a subquery).
7. Vehicles not ridden in the last 90 days of the data.
8. Wallets whose stored balance differs from the sum of their ledger entries (a consistency check — must return 0 rows).
9. For every zone: its target number of vehicles vs. the vehicles available there now that can start a ride (battery check included), showing only shortages.
10. For each spare part, the cheapest supplier and the price difference to the preferred supplier.
11. Staff with their supervisor's name and their team's headcount (self-join).
12. Promo campaigns whose given discounts are above 80 % of their budget.
13. Average hours from opening to resolving a maintenance ticket per city per quarter.
14. Riders who have started a ride from every zone of a given city (relational division with `NOT EXISTS ... NOT EXISTS`).
15. Vehicle models ridden in İzmir but never in Antalya, and models ridden in both (`EXCEPT` and `INTERSECT`).
16. Net ride revenue per city in 2026, with a grand total row (`ROLLUP` or `UNION ALL`).
17. Percentage of reservations started within 2 minutes, per month.
18. ABC classification of vehicles by net ride revenue in 2026: A = top 80 % of revenue, B = next 15 %, C = the rest.
19. Ledger history of one wallet with the running balance after each entry.
20. Rides paid more than 24 hours after they ended, with how many hours late and the rider's total late amount.

### Views
`v_fleet_status` (zone, spot, status, battery and below-minimum flag per vehicle), `v_open_rides` (reserved, active and unpaid ended rides), `v_monthly_revenue`, `v_wallet_balance` (balance, ledger sum, last top-up, low-balance flag below ₺50), and `v_rider_directory` (rider data without the national ID number — the confidential column).

### Procedures and triggers
- Procedures raise messages such as `insufficient wallet balance for ride 10482: need 72.60, balance 41.00` or `zone IZM-07 would keep 1 available vehicle, at least 2 required`.
- Triggers:
  1. after a `wallet_ledger` insert, update the wallet's balance (BR1, BR6);
  2. before a `ride` status update, reject invalid transitions (BR3);
  3. on `ride` insert, fill the unlock fee and minute price from the current tariff if not given (BR4), and when the ride ends keep its billed minutes and net, VAT and gross charge up to date (BR9);
  4. audit trigger: tariff price and wage changes are written to `audit_log` (BR11).

### Concurrency experiments
1. Lost update: a ride payment and a parking-fine charge read the same wallet balance and both write back `old − amount`.
2. Repeatable read: experiment 1 under `REPEATABLE READ`.
3. Deadlock: two fleet operators rebalance the same two vehicles, one in the order V1, V2 and the other in the order V2, V1.
4. Write skew: a zone has exactly 3 available vehicles; two operators concurrently move a different vehicle out of it. Each sees 2 vehicles left, both commit, and only 1 stays (BR5).

### Security
- Clerk-like roles with demo login users: `support_agent`, `fleet_operator`.
- Balance tables changed only through procedures: wallet balances and the status of vehicle.
- Confidential data (BR12): `rider.national_id`, readable only by `support_agent` and `ride_admin`; others use `v_rider_directory`.

### Scenario bonus features

| Feature | Max |
| --- | --- |
| Row-level security: a fleet operator sees and changes only the vehicles, battery swaps and maintenance tickets of their own city | +3 |
| A materialized view of hourly demand per zone (rides started per weekday and hour) with a documented refresh strategy (e.g. `REFRESH ... CONCURRENTLY`) | +2 |
| Window-function analytics: rides per day per city with a 7-day moving average and the change against the same weekday of the previous week | +1 |
