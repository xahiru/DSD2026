# Scholarship Application & Selection Management System

**Course:** Database Design and Domestic Database Systems (YN3012140107) — Final Project
**Folder:** `Final-Project-DB-20243120001-20243120018-20243120026`

| Student ID | Name |
|---|---|
| 20243120001 | MAGAR KRISHNA |
| 20243120018 | PAUDEL SANGAM |
| 20243120026 | LIZA MST SADIA AFRIN |

A complete MySQL 8.0 database system for managing scholarship cycles, student applications,
document verification, reviewer scoring, quota-based award selection, disbursements, security
and auditing. This folder contains the **project implementation only** (SQL files, experiment
scripts, captured evidence). The individual report and slides are separate deliverables.

---

## 1. Requirements checklist

| Assignment requirement | Where it is implemented |
|---|---|
| Requirements / system definition | `README.md` §2, schema in `sql/01_schema.sql` |
| ER model + relational mapping | 20 tables with PK/FK/UNIQUE/CHECK in `sql/01_schema.sql` |
| Normalization up to BCNF | §3 below; comments in `01_schema.sql`, `05_views_functions.sql` |
| Relational algebra | Queries `Q1`–`Q10` in `sql/10_analytical_queries.sql` |
| SQL DDL, tables, constraints | `sql/01_schema.sql` |
| Indexes + storage design | `sql/02_indexes.sql` (InnoDB, utf8mb4, benchmarked indexes) |
| Mock data (50+ records) | `sql/03_seed_reference.sql`, `sql/04_seed_operational.sql` (80 students, 53 applications, 99 reviews, 198 scores, 25 awards, 43 disbursements …) |
| ACID transactions, 2 transactional scenarios | `sp_submit_application`, `sp_allocate_scholarships`, `sp_disburse_award` in `sql/06_procedures.sql`; `experiments/concurrency/` |
| Isolation levels, concurrency control | `experiments/concurrency/run_concurrency.py` → `evidence/concurrency_demo.log` |
| Recovery mechanisms | `sql/11_recovery_demo.sql`, `experiments/recovery/run_recovery.py` → `evidence/recovery_demo.log` |
| User roles and privileges | `sql/08_security_roles.sql` |
| Restricted table access | Row-level views + column/table grants in `sql/05_views_functions.sql`, `sql/08_security_roles.sql`; ownership checks in `sql/07_triggers.sql` |
| SQL injection prevention | `sql/09_injection_demo.sql` (safe bound-parameter search granted to students; vulnerable concatenation procedure is DBA-only) |
| 8+ SQL queries | 10 queries in `sql/10_analytical_queries.sql` |
| One stored procedure or function | 3 procedures + 3 functions (plus 2 demo procedures) |
| One trigger | 14 triggers in `sql/07_triggers.sql` |
| Index performance comparison | `experiments/index_bench/` → `evidence/index_bench_results.md` |
| Extra functional verification | `experiments/functional_tests.py` → `evidence/functional_tests.log` (49 checks) |

---

## 2. System overview

A scholarship office runs several scholarship programmes (`scholarship`), each offered once
per academic term as a `scholarship_cycle` with its own quota, award amount, eligibility
thresholds and time window. Students (`student`) apply to a cycle (`application`) and upload
documents (`application_document`). Committee members (`reviewer`, linked through
`review_assignment`) evaluate applications criterion by criterion (`cycle_criterion`,
`review`, `review_score`). Valid (non-conflicting) reviews produce a weighted score; the
committee runs an allocation procedure that creates `award` rows up to the quota, and the
finance office records `disbursement` installments. `audit_log` and `application_status_log`
keep history, and `app_account` maps database logins to business identities for restricted
views.

### Tables (20)

| Group | Tables |
|---|---|
| Reference | `faculty`, `department`, `academic_term`, `scholarship_category`, `scholarship`, `scholarship_cycle`, `cycle_criterion` |
| People | `student`, `student_term_record`, `reviewer` |
| Application flow | `application`, `application_document`, `application_status_log`, `review_assignment`, `review`, `review_score` |
| Money | `award`, `disbursement` |
| Audit / access | `audit_log`, `app_account` |

### Views and functions (12 views, 3 functions)

- Derived data (never stored twice): `fn_cumulative_gpa`, `fn_earned_credits`, `v_student_gpa`,
  `v_application_score`, `fn_application_score`, `v_cycle_ranking`, `v_application_summary`,
  `v_cycle_eligibility`, `v_open_cycles`, `v_finance_awards`, `v_assignment_details`.
- Row-level security views (filter by `USER()`): `v_student_own_applications`,
  `v_student_own_documents`, `v_reviewer_assignments`, `v_reviewer_scores`.

### Scoring rule

```
review_total = SUM(score / max_score * weight) * 100 / SUM(weight)   -- per review
final_score  = AVG(review_total) over non-conflicting, submitted reviews
```

### Stored procedures (3 + 2 demo)

| Procedure | Purpose |
|---|---|
| `sp_submit_application` | Validates caller identity (students may submit only for themselves), open cycle, time window, GPA/credit/income eligibility, duplicate application; inserts application + documents atomically |
| `sp_allocate_scholarships` | Locks the cycle row (`FOR UPDATE`), ranks reviewed candidates, creates awards for the remaining quota, marks winners; safe under concurrent calls |
| `sp_disburse_award` | Locks the award row, rejects over-payment, records an installment, closes the award when fully paid |
| `sp_find_student_unsafe` / `sp_find_student_safe` | SQL-injection demo (`09_injection_demo.sql`): safe bound search returns non-PII directory columns and is granted to students; unsafe concatenation procedure is `SQL SECURITY INVOKER`, DBA-only and granted to no application role |

### Triggers (14)

1. `trg_application_after_insert`, `trg_application_after_update` — status history log.
2. `trg_assignment_before_insert`, `trg_assignment_before_update` — set/derive `conflict_flag` from reviewer and applicant departments (conflicting reviews are excluded from scoring; the flag cannot be cleared manually).
3. `trg_review_before_insert` — an active reviewer login may only insert a review for its own assignment.
4. `trg_review_score_before_insert`, `trg_review_score_before_update` — score range, criterion/cycle consistency and own-review check for reviewer logins.
5. `trg_review_after_insert` — marks the assignment `completed`.
6. `trg_award_before_insert`, `trg_award_before_update` — amount, cycle-membership and quota guards.
7. `trg_award_after_insert`, `trg_award_after_update`, `trg_award_after_delete` — JSON audit trail.
8. `trg_disbursement_before_insert` — approved-award and over-payment guard.

---

## 3. Normalization notes (for the report)

| Issue | Fix |
|---|---|
| Repeating document columns (`doc1, doc2, doc3`) | 1NF: rows in `application_document`, `UNIQUE(application_id, doc_type)` |
| Repeating rubric columns (`criterion1..3`, `score1..3`) | 1NF: `cycle_criterion` and `review_score(review_id, criterion_id)` |
| Multiple installments per award | 1NF: rows in `disbursement`, `UNIQUE(award_id, installment_no)` |
| `department → faculty` transitive dependency | 3NF/BCNF: separate `faculty` table |
| `scholarship → category → default_amount` | BCNF: `scholarship_category` holds the default amount |
| Derived GPA / weighted score / remaining balance | Not stored: computed by functions/views (`fn_cumulative_gpa`, `v_application_score`, `v_finance_awards`) — no update anomaly |
| Review total keyed by review and criterion | BCNF: `review_score` key is `(review_id, criterion_id)` |

---

## 4. Prerequisites

- **MySQL 8.0** server running locally (developed on 8.0.46, Windows service `MySQL80`).
- MySQL CLI tools in `C:\Program Files\MySQL\MySQL Server 8.0\bin` (override with `-MysqlDir`).
- PowerShell (for `run_all.ps1`) and Python 3 (only for the experiment scripts).
- Binary logging enabled (`log_bin = ON`) for the point-in-time recovery demo — default in MySQL 8.

---

## 5. Quick start

```powershell
cd Final-Project-DB-20243120001-20243120018-20243120026
$env:MYSQL_PWD = "<root password>"
.\run_all.ps1          # rebuilds scholarship_db from scratch and runs 99_verify.sql
```

`run_all.ps1` runs `01 → 09` in order, then `99_verify.sql`. To run the read-only scripts
manually:

```powershell
Get-Content -Raw .\sql\10_analytical_queries.sql | mysql -u root --default-character-set=utf8mb4 --table
Get-Content -Raw .\sql\11_recovery_demo.sql        | mysql -u root --default-character-set=utf8mb4 --table
```

`sql/11_recovery_demo.sql` is a reference runbook (settings and recovery commands);
the executed recovery demo is `experiments/recovery/run_recovery.py`.

---

> **Folder note:** this documentation belongs to the `database/` folder.
> Commands and paths below are written relative to the project root / `database/` folder.

## 6. Folder structure

```
database/
├─ README.md
├─ DEMO_GUIDE.md                  # Workbench walkthrough + live demo cheat sheet
├─ run_all.ps1                     # one-shot rebuild + verification
├─ sql/
│  ├─ 01_schema.sql                # database + 20 tables (PK/FK/UNIQUE/CHECK)
│  ├─ 02_indexes.sql               # 4 benchmarked secondary indexes
│  ├─ 03_seed_reference.sql        # faculties, departments, terms, categories, scholarships, reviewers, cycles, criteria
│  ├─ 04_seed_operational.sql      # 80 students, 320 term records, 53 applications, 94 docs, 102 assignments, 99 reviews, 198 scores, 25 awards, 43 disbursements
│  ├─ 05_views_functions.sql       # 3 functions + 12 views (incl. restricted views)
│  ├─ 06_procedures.sql            # 3 business stored procedures
│  ├─ 07_triggers.sql              # 14 triggers (integrity + ownership + audit + status log)
│  ├─ 08_security_roles.sql        # 5 roles, 6 demo users, least-privilege grants
│  ├─ 09_injection_demo.sql        # safe student search; DBA-only vulnerable demo procedure
│  ├─ 10_analytical_queries.sql    # Q1-Q10 reporting queries
│  ├─ 11_recovery_demo.sql         # recovery runbook / inspection script
│  ├─ 12_demo_showcase.sql         # safe read-only / rolled-back Workbench demo
│  └─ 99_verify.sql                # object counts, row counts, 8 integrity checks
├─ experiments/
│  ├─ functional_tests.py          # procedures, triggers, roles, injection (49 checks)
│  ├─ concurrency/
│  │  ├─ run_concurrency.py        # orchestrates overlapping MySQL sessions
│  │  ├─ session_t1_a.sql, session_t1_b.sql            # duplicate submission race
│  │  ├─ session_t2_naive_a.sql, session_t2_naive_b.sql # over-award (no lock)
│  │  └─ session_t2_fixed_a.sql, session_t2_fixed_b.sql # locked stored procedure
│  ├─ index_bench/
│  │  ├─ bulk_generate.py          # deterministic bulk data generator (20k students, 32k apps ...)
│  │  └─ run_index_bench.py        # baseline vs indexed EXPLAIN ANALYZE
│  └─ recovery/
│     └─ run_recovery.py           # crash rollback + backup + binlog PITR
└─ evidence/                       # captured outputs (ready to paste into report/PPT)
   ├─ functional_tests.log
   ├─ concurrency_demo.log
   ├─ index_bench_results.md
   ├─ recovery_demo.log
   ├─ queries_output.txt
   └─ backup_full.sql
```

---

## 7. Demo logins

All accounts are `@localhost` only. Passwords are demo passwords.

| Login | Password | Role | Can do | Cannot do |
|---|---|---|---|---|
| `s20243120001` | `Student@123` | `role_student` | View own applications/documents, open cycles; call `sp_submit_application` (own student only) and `sp_find_student_safe` (non-PII directory search) | Read `student`, `application`, `review_score`, other students' sensitive data, or call `sp_find_student_unsafe` |
| `s20243120018` | `Student@123` | `role_student` | Same as above (different own data) | Same as above |
| `rev_li` | `Reviewer@123` | `role_reviewer` | View own assignments and own scores (`v_reviewer_assignments`, `v_reviewer_scores`), read criteria, insert reviews and scores for own assignments | Read student contact data, base `review` / `review_score` / `review_assignment` tables, other reviewers' data, or insert for assignments not theirs |
| `com_wang` | `Committee@123` | `role_committee` | Management views, cycle/criteria, assign reviewers (update assignment status/due date), verify documents, call `sp_allocate_scholarships` | Direct `student` table (contact data) or change the derived `conflict_flag` |
| `fin_zhao` | `Finance@123` | `role_finance` | `v_finance_awards`, `disbursement`, call `sp_disburse_award` | `student`, applications, scoring tables |
| `admin_app` | `Admin@123` | `role_admin` | Everything in `scholarship_db` (including the DBA-only injection demo procedure) | MySQL global administration |
| `root` | (your installation) | DBA | Build, experiments, backup/restore | — |

`root` is only needed by `run_all.ps1` and the experiment scripts.

---

## 8. Seed data and demo scenarios

| Scenario | Where it lives | Used by |
|---|---|---|
| 8 completed cycles with awards/disbursements (cycles 1–6 fully disbursed, cycle 7 partially paid, cycle 8 pending) | `04_seed_operational.sql` | Q2, Q4, Q8, Q9, `v_finance_awards`, `sp_disburse_award` |
| Cycle 9: `reviewing`, quota 3, 6 reviewed candidates (scores 95, 92.8, 89, 86, 83, 80); one review is conflict-flagged and excluded | cycle 9 / apps 42–47 | quota-race experiment, Q1, Q10 |
| Cycle 10: `closed`, 4 applications, only 5 of 8 reviews submitted | cycle 10 / apps 48–51 | Q1, partial-review handling |
| Cycle 11: `open` now (window is `NOW()-10d … NOW()+20d`), 2 submitted applications, Krishna eligible and not yet applied | cycle 11 / apps 52–53 | `sp_submit_application` demo, T1, Q3 |
| Cycle 12: `draft` (not open) | — | rejection tests, isolation demos |

Demo student `20243120001` (Magar Krishna): CGPA 3.80, 88 credits, applications 1 (awarded),
16 (rejected), 27 (awarded — repeat recipient in Q8), 46 (under review in cycle 9).

Reset after experiments: just run `.\run_all.ps1` again.

---

## 9. Running the experiments

All scripts read the root password from `MYSQL_PWD` and use the default MySQL path
(`C:\Program Files\MySQL\MySQL Server 8.0\bin`) — override with `$env:MYSQL_EXE`.

```powershell
$env:MYSQL_PWD = "<root password>"

python experiments\functional_tests.py                 # -> evidence\functional_tests.log
python experiments\concurrency\run_concurrency.py      # -> evidence\concurrency_demo.log  (about 35 s)
python experiments\index_bench\run_index_bench.py      # -> evidence\index_bench_results.md (about 20 s)
python experiments\recovery\run_recovery.py            # -> evidence\recovery_demo.log + backup_full.sql
```

Cleanest order after a fresh `run_all.ps1`: functional → concurrency → index bench → recovery.
The concurrency and recovery scripts clean up after themselves; the index benchmark uses its own
temporary schema `scholarship_bench` and drops it at the end.

### Headline results (see `evidence/` for the full logs)

- **T1 duplicate submission race:** both sessions read "no existing application"; session B's
  `INSERT` waits on A's uncommitted row and then fails with
  `ERROR 1062 Duplicate entry '20243120001-11' for key 'application.uq_application_student_cycle'`.
  Exactly 1 application exists — the UNIQUE constraint, not the application-level check, is the real guard.
- **T2 quota race (cycle 9, quota 3, budget 15000):**
  naive two-session allocation (no lock) → **6 awards / 30000.00 (over-award)**;
  `sp_allocate_scholarships` with `SELECT … FOR UPDATE` → **3 awards / 15000.00** (second caller waits, then creates 0).
- **T3 isolation levels:** `READ COMMITTED` allows a non-repeatable read and a phantom row;
  `REPEATABLE READ` prevents both via its snapshot; `SERIALIZABLE` blocks the phantom insert
  (`ERROR 1205 Lock wait timeout exceeded`).
- **Index benchmark** (32,000 applications, 64,000 reviews, 128,000 scores; min of 3 `EXPLAIN ANALYZE` runs):
  BQ1 9.66 → 0.16 ms (59×), BQ2 14.70 → 0.31 ms (48×), BQ4 139 → 32.4 ms (4.3×).
  A covering index on `review_score` (BQ3) and a single-column `application(status)` index
  gave no gain and were **rejected** — see `evidence/index_bench_results.md` for plans and numbers.
- **Recovery:** (R1) killing a session with an open transaction rolls the uncommitted update back
  via the undo log while committed data stays intact; (R2) `DROP DATABASE` → restore
  `evidence/backup_full.sql` → replay binlog from P0 to P1 → the post-backup changes are recovered.
- **Security:** role logins are denied base tables; row-level views show only own applications
  (student) or own assignments/scores (reviewer). Reviewer writes are INSERT-only on `review` /
  `review_score` and BEFORE INSERT triggers check ownership; `conflict_flag` is recomputed on every
  update and the committee cannot edit it. `sp_submit_application` rejects students submitting for
  another student. `sp_find_student_safe` returns only directory columns (id, name, dept) and
  0 rows for empty/short input or the payload `x%' OR '1'='1' -- `; the deliberately vulnerable
  `sp_find_student_unsafe` is `SQL SECURITY INVOKER`, granted to no application role, and only
  root/admin can run it for the demo (it then leaks all 80 student contact rows).

---

## 10. Notes

- MySQL has no native row-level security, so row filtering is implemented with views that match
  `SUBSTRING_INDEX(USER(), '@', 1)` against `app_account.db_username`. Base tables are not granted
  to student/reviewer/committee/finance roles. Reviewer writes are restricted to own assignments
  by BEFORE INSERT triggers checking the caller's `app_account` mapping; reviewer base-table
  `SELECT` on `review` / `review_score` is not granted (own data is read via the restricted views).
- `SET GLOBAL log_bin_trust_function_creators = 1;` is executed by `run_all.ps1` (needed on some
  configurations when binary logging is ON and a function is created); it resets on MySQL restart.
- Demo passwords are for local demonstration only and are not used anywhere in production.
- The application layer is optional in the brief and is intentionally not included; SQL injection is
  demonstrated at the stored-procedure/CLI level instead.
