# Scholarship Application & Selection Management System

**Course:** Database Design and Domestic Database Systems (YN3012140107) — Final Project
**Folder:** `Final-Project-DB-20243120001-20243120018-20243120026`

| Student ID | Name |
|---|---|
| 20243120001 | MAGAR KRISHNA |
| 20243120018 | PAUDEL SANGAM |
| 20243120026 | LIZA MST SADIA AFRIN |

A complete MySQL 8.0 database project for managing scholarship cycles, student applications,
document verification, reviewer scoring, quota-based award selection, disbursements, security
and auditing. Everything lives in the `database/` folder (SQL files, experiment scripts,
captured evidence and guides), with an optional Flask + MySQL web portal in `web/`.

```
Final-Project-DB-20243120001-20243120018-20243120026/
├─ README.md          <- this file (overview)
├─ database/          <- complete database project (SQL, experiments, evidence, guides)
└─ web/               <- Flask web portal for students, reviewers, committee, finance and admin
```

## Quick start

```powershell
cd database
$env:MYSQL_PWD = "<root password>"
.\run_all.ps1
```

`run_all.ps1` rebuilds `scholarship_db` from scratch (runs `sql/01` … `09`, then `99_verify.sql`).

## Web version (optional)

```powershell
cd web
python -m pip install -r requirements.txt
python app.py
```

Open **http://127.0.0.1:5050** and pick a demo role on the login screen. See `web/README.md`
for demo accounts, portal features and configuration.

## What is inside `database/`

| Area | Files |
|---|---|
| Schema | `sql/01_schema.sql` — 20 tables with PK/FK/UNIQUE/CHECK constraints, normalized to BCNF |
| Indexes | `sql/02_indexes.sql` — 4 benchmarked indexes |
| Seed data | `sql/03_seed_reference.sql`, `sql/04_seed_operational.sql` — 80 students, 320 term records, 53 applications, 102 assignments, 99 reviews, 198 scores, 25 awards, 43 disbursements |
| Views / functions | `sql/05_views_functions.sql` — 12 views + 3 functions (GPA, weighted score, ranking, restricted views) |
| Procedures | `sql/06_procedures.sql` — `sp_submit_application`, `sp_allocate_scholarships`, `sp_disburse_award` |
| Triggers | `sql/07_triggers.sql` — 14 triggers (status log, derived conflict flag, reviewer ownership, score bounds, quota / over-payment guards, JSON audit) |
| Security | `sql/08_security_roles.sql`, `sql/09_injection_demo.sql` — 5 roles, 6 demo users, restricted views, view/trigger-enforced ownership, safe non-PII search (vulnerable procedure is DBA-only) |
| Queries | `sql/10_analytical_queries.sql` — 10 reporting/analytical queries |
| Recovery | `sql/11_recovery_demo.sql` + `experiments/recovery/run_recovery.py` |
| Workbench demo | `sql/12_demo_showcase.sql` — safe read-only / rolled-back showcase script |
| Verification | `sql/99_verify.sql` — object counts, row counts and integrity checks |
| Experiments | `experiments/functional_tests.py`, `experiments/concurrency/`, `experiments/index_bench/`, `experiments/recovery/` |
| Evidence | `evidence/` — captured outputs (`functional_tests.log`, `concurrency_demo.log`, `index_bench_results.md`, `recovery_demo.log`, `queries_output.txt`, `backup_full.sql`) |
| Documentation | `database/README.md` (full docs, requirements checklist, normalization notes, demo logins), `database/DEMO_GUIDE.md` (MySQL Workbench walkthrough and live demo cheat sheet) |

See **`database/README.md`** for the full database documentation, **`database/DEMO_GUIDE.md`** for the
Workbench guide and demo flow, and **`web/README.md`** for the web portal.
