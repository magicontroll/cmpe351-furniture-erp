Scenario: S1 — Furniture ERP.

# Çınar Furniture Works — PostgreSQL Database Project

Private repository: https://github.com/magicontroll/cmpe351-furniture-erp

Individual CMPE351 project. Target: PostgreSQL 17 (the assignment also permits 16).

## Current status

M1 design package: requirements, ER diagram v1 (24 entities), and B2/B3 normalization with a PostgreSQL reconstruction check. M1 uses Git tag `m1` and has a separate classroom submission.

M2 implements the 24-table ERP schema, deterministic 2026 sample data, 20 business queries and five views. The schema covers sales, purchasing, production, inventory, invoicing, payments and employees. The sample ledger reconciles with warehouse balances and source documents. Transactional enforcement for live operations is part of the final milestone.

- [Assignment](docs/PROJECT_SPEC.md)
- [Requirements and enforcement plan](docs/REQUIREMENTS.md)
- [Requirements PDF](docs/REQUIREMENTS.pdf)
- [ER diagram v1](docs/ER.pdf), [editable diagram](docs/ER.svg) and [model notes](docs/ER_MODEL.md)
- [ER notes PDF](docs/ER_NOTES.pdf)
- [B2/B3 normalization](docs/NORMALIZATION.md) and [PDF](docs/NORMALIZATION.pdf)
- [Verification status](docs/VALIDATION.md) and [PostgreSQL output](docs/normalization-output.txt)
- [Final M1 review](docs/M1_REVIEW.md) and [fresh-database command/version/assertion output](docs/m1-final-check.txt)

## Verification and reproduction

With `psql` and `createdb` on `PATH`, run these commands from the repository root. Use your normal PostgreSQL connection settings. On Windows, run the shell command under Git Bash.

```sh
createdb cmpe351_m2_check
sh build.sh -d cmpe351_m2_check
psql -X -v ON_ERROR_STOP=1 -d cmpe351_m2_check -f sql/check_m2_inventory.sql
psql -X -v ON_ERROR_STOP=1 -d cmpe351_m2_check -f sql/check_m2.sql
psql -X -v ON_ERROR_STOP=1 -d cmpe351_m2_check -f sql/10_queries.sql
```

The test scripts roll back their changes. The inventory test covers separate balances for the same item in two warehouses and rejects a duplicate at one warehouse (`23505`), a product used as a BOM material (`23503`) and a positive stock issue (`23514`). The M2 check verifies the seed volumes, 2026 activity, ledger and financial totals. It also demonstrates an allowed update through `v_open_sales_orders` and a rejected status change (`44000`). The expected `psql` exit code is `0` because the tests catch the expected violations. An unexpected SQL error with `ON_ERROR_STOP` exits with code `3`.

On 11 December 2026, PostgreSQL 17.12 built the schema, views and seed in a fresh `template0` database in single-user mode. The build SQL took under two seconds, both M2 test suites passed, and all 20 business questions returned the row counts documented above each query. Q03 includes both required forms. The shell launcher was not timed in that run. Use `sql/00_reset.sql` only in an existing disposable project database if you need to explicitly drop and rebuild its ERP schema.

The seed uses Turkish local dates, historical line prices and a mix of completed and in-progress documents. The suppliers, employees and customer records are synthetic. Inventory value uses the last received purchase cost and counts positions without a purchase price separately. ABC consumption uses the purchase cost at the movement date, with the preferred offer as the fallback.

The reconstruction sample creates temporary tables and rolls back:

```sh
psql -X -v ON_ERROR_STOP=1 -d cmpe351 -f sql/normalization_check.sql
```

Use PostgreSQL 16 or 17; [local connection guide](docs/LOCAL_POSTGRES.md). The expected notice is `PASS: atomic and telephone reconstructions match in both directions`.

To regenerate documents: install Node.js with `@viz-js/viz` resolvable by Node, and Python with `reportlab`, `pypdf` and `Pillow`. Run `node tools/render_er.cjs`, then `python tools/render_m1.py`, then `python tools/check_m1.py`. PDF generation currently uses Windows Arial fonts. Poppler previews are optional; the checker skips the contact sheet when previews are absent. This is a document toolchain, not the required final database build.sh.

## Next steps

The M2 classroom entry takes the repository URL and tag `m2`. Final work covers stored routines, triggers, privileges, performance and concurrency experiments, the report and the demo video. The salary access conflict identified in REQUIREMENTS.md remains an explicit clarification item for final security implementation.

## Feedback

Track lecturer feedback through GitHub Issues. Reply on each issue, reference the relevant change when resolved, and keep issues open while clarification or further work is needed.

## Milestones

M1: 29 November 2026; M2: 13 December 2026; Final: 27 December 2026. All deadlines are 23:59 UTC+03:00.

## AI assistance

OpenAI Codex assisted with assignment analysis, the initial requirements and ER design, normalization explanations, and the M2 SQL schema, data generator, queries, views, build and verification scripts. The student must review, understand and be able to modify all submitted work.
