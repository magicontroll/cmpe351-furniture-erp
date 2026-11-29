Scenario: S1 — Furniture ERP.

# Çınar Furniture Works — PostgreSQL Database Project

Private repository: https://github.com/magicontroll/cmpe351-furniture-erp

Individual CMPE351 project. Target: PostgreSQL 17 (the assignment also permits 16).

## Current status

M1 design package: requirements, ER diagram v1 (24 entities), and B2/B3 normalization with a PostgreSQL reconstruction check. The enforcement mechanisms described in the design are planned and have not been implemented.

The ERP schema, build script and final-project tests are not implemented yet. M1 delivery uses Git tag `m1`; classroom submission must be made separately. Lecturer `malibayram` has accepted collaborator access. Reviews [#1](https://github.com/magicontroll/cmpe351-furniture-erp/issues/1) and [#2](https://github.com/magicontroll/cmpe351-furniture-erp/issues/2) were checked on 29 November 2026 and remain open: clean-database normalization verification is recorded below; the requested M2 schema work is still pending.

- [Assignment](docs/PROJECT_SPEC.md)
- [Requirements and enforcement plan](docs/REQUIREMENTS.md)
- [Requirements PDF](docs/REQUIREMENTS.pdf)
- [ER diagram v1](docs/ER.pdf), [editable diagram](docs/ER.svg) and [model notes](docs/ER_MODEL.md)
- [ER notes PDF](docs/ER_NOTES.pdf)
- [B2/B3 normalization](docs/NORMALIZATION.md) and [PDF](docs/NORMALIZATION.pdf)
- [Verification status](docs/VALIDATION.md) and [PostgreSQL output](docs/normalization-output.txt)
- [Final M1 review](docs/M1_REVIEW.md) and [fresh-database command/version/assertion output](docs/m1-final-check.txt)

## Verification and reproduction

The reconstruction sample creates temporary tables and rolls back:

```sh
psql -X -v ON_ERROR_STOP=1 -d cmpe351 -f sql/normalization_check.sql
```

Use PostgreSQL 16 or 17; [local connection guide](docs/LOCAL_POSTGRES.md). The expected notice is `PASS: atomic and telephone reconstructions match in both directions`.

To regenerate documents: install Node.js with `@viz-js/viz` resolvable by Node, and Python with `reportlab`, `pypdf` and `Pillow`. Run `node tools/render_er.cjs`, then `python tools/render_m1.py`, then `python tools/check_m1.py`. PDF generation currently uses Windows Arial fonts. Poppler previews are optional; the checker skips the contact sheet when previews are absent. This is a document toolchain, not the required final database build.sh.

## Next steps

Submit the repository URL and `m1` tag to the classroom M1 entry by 29 November, 23:59 UTC+03:00. Then begin M2 with the requested project-scoped reset, BOM/stock movement constraints, seed data and reproducible invalid-movement assertions. The salary access conflict identified in REQUIREMENTS.md remains an explicit clarification item for final security implementation.

## Feedback

Track lecturer feedback through GitHub Issues. Reply on each issue, reference the relevant change when resolved, and keep issues open while clarification or further work is needed.

## Milestones

M1: 29 November 2026; M2: 13 December 2026; Final: 27 December 2026. All deadlines are 23:59 UTC+03:00.

## AI assistance

OpenAI Codex assisted with assignment analysis, the initial requirements and ER design, normalization explanations, verification scripts and document preparation. The student must review, understand and be able to modify all submitted work. No real database performance or concurrency results have been produced.
