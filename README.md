Scenario: S1 — Furniture ERP.

# Çınar Furniture Works — PostgreSQL Database Project

Private repository: https://github.com/magicontroll/cmpe351-furniture-erp

Individual CMPE351 project. Target: PostgreSQL 17 (the assignment also permits 16).

## Current status

M1 design package: requirements, ER diagram v1 (24 entities), and B2/B3 normalization with a PostgreSQL reconstruction check. M1 uses Git tag `m1` and has a separate classroom submission.

M2 starts with nine tables for departments, employees, warehouses, items, product and material subtypes, BOM lines, stock balances and stock movements. The initial constraints cover BOM keys, on-hand quantities and movement directions. Transactional ledger reconciliation, document references, and transfer pairing require the order schemas and routines. Seed data, business queries and views remain part of M2.

- [Assignment](docs/PROJECT_SPEC.md)
- [Requirements and enforcement plan](docs/REQUIREMENTS.md)
- [Requirements PDF](docs/REQUIREMENTS.pdf)
- [ER diagram v1](docs/ER.pdf), [editable diagram](docs/ER.svg) and [model notes](docs/ER_MODEL.md)
- [ER notes PDF](docs/ER_NOTES.pdf)
- [B2/B3 normalization](docs/NORMALIZATION.md) and [PDF](docs/NORMALIZATION.pdf)
- [Verification status](docs/VALIDATION.md) and [PostgreSQL output](docs/normalization-output.txt)
- [Final M1 review](docs/M1_REVIEW.md) and [fresh-database command/version/assertion output](docs/m1-final-check.txt)

## Verification and reproduction

With `psql` on `PATH`, create an empty database and run the initial M2 build and inventory check from the repository root:

```sh
createdb cmpe351_m2_check
sh build.sh -d cmpe351_m2_check
psql -X -v ON_ERROR_STOP=1 -d cmpe351_m2_check -f sql/check_m2_inventory.sql
```

The check rolls back its sample data. Expect three `PASS` notices, including `stock_movement_quantity_direction` rejecting a positive stock issue with SQLSTATE `23514`. The check catches the expected SQL errors, so the expected `psql` exit code is `0`. With `ON_ERROR_STOP`, an unexpected SQL error in the script exits with code `3`.

On 9 December 2026, both SQL files ran in a fresh `template0` database using PostgreSQL 17.12 in single-user mode. The schema created nine tables. All three inventory checks passed, including the BOM foreign key rejection (`23503`) and the movement direction rejection (`23514`). The BOM and movement tables remained empty after rollback. This run verified the SQL scripts directly.

The reconstruction sample creates temporary tables and rolls back:

```sh
psql -X -v ON_ERROR_STOP=1 -d cmpe351 -f sql/normalization_check.sql
```

Use PostgreSQL 16 or 17; [local connection guide](docs/LOCAL_POSTGRES.md). The expected notice is `PASS: atomic and telephone reconstructions match in both directions`.

To regenerate documents: install Node.js with `@viz-js/viz` resolvable by Node, and Python with `reportlab`, `pypdf` and `Pillow`. Run `node tools/render_er.cjs`, then `python tools/render_m1.py`, then `python tools/check_m1.py`. PDF generation currently uses Windows Arial fonts. Poppler previews are optional; the checker skips the contact sheet when previews are absent. This is a document toolchain, not the required final database build.sh.

## Next steps

Continue M2 with the remaining business tables, project-scoped reset, seed data, queries and views. The salary access conflict identified in REQUIREMENTS.md remains an explicit clarification item for final security implementation.

## Feedback

Track lecturer feedback through GitHub Issues. Reply on each issue, reference the relevant change when resolved, and keep issues open while clarification or further work is needed.

## Milestones

M1: 29 November 2026; M2: 13 December 2026; Final: 27 December 2026. All deadlines are 23:59 UTC+03:00.

## AI assistance

OpenAI Codex assisted with assignment analysis, the initial requirements and ER design, normalization explanations, verification scripts and document preparation. It also assisted with the initial M2 schema, build script and inventory checks. The student must review, understand and be able to modify all submitted work. No real database performance or concurrency results have been produced.
