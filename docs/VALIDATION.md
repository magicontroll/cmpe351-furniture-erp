# M1 validation status — updated 29 November 2026

## Performed

- Confirmed the copied assignment SHA-256 matches the supplied file: A5F789401C44673C59C70E0778C865E7F4173DD22E1863A077E80C9390001E7B.
- Exhaustively enumerated candidate keys using the FD closure algorithm in tools/check_m1.py: B2 atomic relation has exactly {order_no, product_code}; B3 has exactly {material_code, supplier_no} and {material_code, buyer_id}. Assertions passed.
- Generated the diagram from the entity/relationship tables: 24 operational entities and 36 relationships. B3's independent buyer-assignment exercise is excluded from the operational ERP. Source: ER_MODEL.md, generated ER.dot and ER.svg, vector output ER.pdf.
- Generated and extracted text from REQUIREMENTS.pdf (3 pages), NORMALIZATION.pdf (3), ER_NOTES.pdf (3) and ER.pdf (1 large-format page).
- Rendered all PDF pages with bundled Poppler and inspected the document contact sheet and the full ER image. No clipped document text was observed. The large overview diagram is intended for zooming; dense edge labels are supplemented by the explicit relationship table in ER_NOTES.pdf. Poppler emitted fallback-font notices for Symbol/ArialUnicode; the rendered content was visible.
- Installed project-local PostgreSQL 17.12 from the EDB Windows ZIP linked by PostgreSQL.org. Verified psql/server version and connection to the dedicated cmpe351 database on 127.0.0.1:54329. No Windows service or system PATH changes were made. Setup and restart commands: LOCAL_POSTGRES.md.
- Executed sql/normalization_check.sql with psql -X and ON_ERROR_STOP=1 against PostgreSQL 17.12. Process exit code: 0. Both directions of the atomic reconstruction and phone reconstruction passed EXCEPT ALL checks, including a customer with no phone. Real output is saved in normalization-output.txt.
- Verified the test ended in ROLLBACK and the database had zero persistent project tables afterward. Restarted the local server cleanly and reconnected successfully.

## Not performed / remaining

- The SQL evidence covers the five-row normalization sample, not arbitrary production data or the later ERP schema. The general losslessness argument remains in NORMALIZATION.md.
- The ERP schema, seed, functions, procedures, triggers, concurrency tests, security and final build are not implemented yet; these belong to subsequent implementation work.
- The general auditor-read-all requirement conflicts with S1's salary-only-HR/admin rule. The proposed restrictive interpretation requires lecturer clarification before security implementation.
- These PDFs are M1 working drafts. They have not been reviewed by the student or submitted; no final REPORT.pdf, milestone tag or classroom submission has been created. Lecturer access was accepted and verified on 26 November; there were no GitHub issues at that check.

## Repository preparation — 22 November 2026

- Created the private repository https://github.com/magicontroll/cmpe351-furniture-erp under the authenticated student's account.
- Initialized the local Git repository on main. Verified that .local/pgpass.conf, the local PostgreSQL data and tmp/ render previews are ignored. Local runtime binaries, database files and credentials are not part of the project commit.
- This repository preparation does not constitute an M1 classroom submission or lecturer access invitation.

Next step: review the M1 design and prepare Git version history before creating the milestone tag. Resolve the salary/auditor conflict before final security implementation. The final report must include real outputs, not expected output copied from the assignment.

## M1 review — 26 November 2026

- Rechecked the required modelling cases: weak order lines, attributed Product–Material and Supplier–Material M:N relationships, recursive employee supervision, total/disjoint Item specialization and its alternative.
- Regenerated all four PDFs from current source. Moved paired cardinality labels along edges to keep them away from crowded entity endpoints; the PDF legend and relationship table explain the notation.
- Re-ran exhaustive candidate-key checks successfully. Rendered PDF previews and inspected document pages and the revised ER overview.
- Re-executed sql/normalization_check.sql on the local PostgreSQL instance on 26 November: exit code 0, both reconstruction checks PASS, followed by ROLLBACK. Refreshed normalization-output.txt with this actual run.
- The M1 package is prepared for review; this status does not claim implementation of the operational database or submission to the classroom.

## Final M1 check — 29 November 2026

- Checked lecturer issues #1 and #2. Both request further M2 work; #1 also requests a clean-database normalization run.
- Created a separate database from template0, confirmed zero user tables, ran sql/normalization_check.sql using PostgreSQL 17.12 and ON_ERROR_STOP=1, and confirmed PASS, ROLLBACK and zero persistent user tables afterward. Exit code 0. Full version/command/output: m1-final-check.txt.
- Re-ran tools/check_m1.py: exhaustive candidate-key enumeration and all four PDF extraction checks passed. The PDFs are unchanged from the 26 November visual review.
- M1 deliverable coverage and remaining feedback are recorded in M1_REVIEW.md. The full ERP schema/build remains M2 work. No classroom submission was performed.
