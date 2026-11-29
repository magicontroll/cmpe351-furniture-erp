# M1 final check — 29 November 2026

## Deliverable coverage

| Required M1 item | Repository evidence | Check |
| --- | --- | --- |
| Scenario on first README line | README.md | Scenario: S1 — Furniture ERP. |
| Requirements, actors/tasks and assumptions | REQUIREMENTS.md / REQUIREMENTS.pdf | Present; BR1–BR12 enforcement is a plan, not claimed implemented behavior |
| ER v1 with at least 14 entity types | ER.pdf / ER_MODEL.md / ER.svg | 24 entities, 36 relationships, attributes and PKs |
| Weak entity | SalesOrderLine and PurchaseOrderLine | Composite document + line_no identification |
| Two attributed M:N relationships | BOM and SupplierOffer | Quantities/waste and price/lead-time/preferred attributes |
| Recursive relationship | Employee supervision | Optional manager, zero-or-many reports |
| Specialization and justification | Item -> Product / Material | Total/disjoint decision and alternative discussed |
| B2 1NF, candidate keys, 2NF/3NF/BCNF | NORMALIZATION.md / NORMALIZATION.pdf | Closure/key calculations and violating dependencies recorded |
| Losslessness/dependency preservation | NORMALIZATION.md; sql/normalization_check.sql | General proof plus two-way EXCEPT ALL sample assertions |
| B2 extra question | NORMALIZATION.md | Current list_price versus historical unit_price, BR4 |
| B3 3NF-not-BCNF exercise | NORMALIZATION.md | Both candidate keys, BCNF split and lost dependency counterexample |

## Fresh execution evidence

The normalization script was executed on PostgreSQL 17.12 in a newly created database from template0 on 29 November. There were zero user tables before and after. Both reconstruction checks passed, the transaction ended with ROLLBACK, and psql exited 0. The command, database identity, version and output are in m1-final-check.txt. Candidate-key enumeration and PDF text checks also passed again.

The PDFs were visually reviewed on 26 November and have not changed since that review. No timing, full ERP build or concurrency result is inferred from these M1 checks.

## Lecturer reviews and remaining work

- Issue #1 (27 November) requested fresh-database normalization evidence and an M2 start. The fresh-database evidence is now included; the M2 portion remains pending.
- Issue #2 (29 November) requested one concrete M2 BOM/inventory schema change with build/assertion evidence. This has not been implemented as part of the M1 final check.
- Both issues remain open. No comment has been posted on the student's behalf in this check.
- The salary/auditor access tension remains documented for clarification before final security implementation.

## Submission

Private repository: https://github.com/magicontroll/cmpe351-furniture-erp

M1 tag: m1. Deadline: 29 November 2026, 23:59 Türkiye time (UTC+03:00).

Publishing files/tag on GitHub does not submit the classroom form. Enter the repository URL and m1 in the M1 entry and submit before the deadline. Only the tagged commit is graded.
