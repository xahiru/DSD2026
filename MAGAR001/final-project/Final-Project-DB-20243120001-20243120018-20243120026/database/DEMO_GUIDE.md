# Demo & Workbench Guide

How to open the project in MySQL Workbench and what to show when the teacher asks.

---

## 1. Open the database in MySQL Workbench

1. Open **MySQL Workbench**.
2. Click the local MySQL connection (`MySQL80` / Local instance) — user `root`, password is your MySQL root password.
   - No connection listed? Click **`+`** next to MySQL Connections:
     - Connection Name: `Scholarship DB (root)`
     - Hostname: `127.0.0.1`, Port: `3306`, Username: `root`
     - **Store in Vault…** → enter password → **Test Connection** → OK.
3. Once connected, open a query tab (`File → New Query Tab`, `Ctrl+T`).
4. In the toolbar just above the editor, set the **Schema** dropdown to **`scholarship_db`**.
   - If you don't see it: left panel **Schemas** → right-click → **Refresh All** → expand `scholarship_db`
     (Tables, Views, Stored Procedures, Functions are all there).
5. New Query Tab → paste/run `USE scholarship_db;` if you prefer typing it.

> The database is already built (and `run_all.ps1` can rebuild it any time). You do **not** need
> Workbench to run the build to demo it.

### If you want to rebuild from Workbench (optional)

`01_schema.sql` drops and recreates `scholarship_db`, so **only do this when you are ready to reset**.
Easier: in PowerShell in the project folder:

```powershell
$env:MYSQL_PWD = "<root password>"
.\run_all.ps1
```

Or via Workbench: `File → Open SQL Script` → `sql/01_schema.sql` → click the **lightning bolt
(Execute SQL Script)** button; repeat in order `02`, `03`, `04`, `05`, `06`, `07`, `08`, `09`
(scripts with `DELIMITER $$` must be run with *Execute SQL Script*, not statement-by-statement).
Then refresh Schemas. Afterwards run `sql/99_verify.sql` to confirm counts.

---

## 2. Run the showcase script (safe demo file)

Open **`sql/12_demo_showcase.sql`** in Workbench (`File → Open SQL Script`).

- Run everything: click **Execute SQL Script** (lightning icon).
- Or better for presenting: select one section at a time and press **`Ctrl+Enter`** (Execute
  Selection / Current Statement). Multiple result grids appear in tabs at the bottom.

The showcase script is **safe**: all `UPDATE` experiments are wrapped in
`START TRANSACTION … ROLLBACK`, so it leaves the data unchanged. It contains:

| Section | Shows |
|---|---|
| A | 20 tables, 12 views, 14 triggers, 8 routines, row counts (50+ rows per major table) |
| B | Normalization (one row per criterion/score), derived GPA, weighted ranking, conflict-of-interest exclusion |
| C | `ROLLBACK` demo, status-log trigger, JSON audit trigger |
| D | Finance view: award amount, paid, remaining balance |
| E | Indexes + `EXPLAIN ANALYZE` |

### Workbench settings worth knowing
- **Expected red errors**: a red error message is sometimes the right answer (e.g. permission
  denied, duplicate rejected). Look at the *Action Output* panel at the bottom.
- **Safe Updates** may block `UPDATE`/`DELETE` without a key column in `WHERE` — our demo
  statements use primary keys, so it works as-is. If you need to disable it:
  `Edit → Preferences → SQL Editor → uncheck "Safe Updates"`, then reconnect.
- **Autocommit** is ON by default; explicit `START TRANSACTION` / `ROLLBACK` in the showcase
  works regardless.
- **Refresh schema** after any rebuild: right-click Schemas → Refresh All.

---

## 3. "Show me something" — quick answers by topic

| If the teacher asks… | Do this | Say this |
|---|---|---|
| **ER / database design** | Workbench menu **Database → Reverse Engineer** (`Ctrl+R`) → select `scholarship_db` → tick all tables → Execute → EER diagram opens. Export with `File → Export → Export as PNG`. Or expand Tables in the sidebar. | 20 tables in 5 groups; 7 reference, 3 people, 6 application flow, 2 money, 2 audit/access. |
| **Normalization / BCNF** | Showcase **Section B**; or run `SELECT * FROM cycle_criterion WHERE cycle_id=9;` and `SELECT * FROM review_score LIMIT 10;` | Repeating columns (`criterion1..3`, `score1..3`) removed with child tables; derived GPA/score never stored; `department → faculty` and `category → default_amount` split into own tables. |
| **A transaction / ACID** | Showcase **Section C1**: value is 3000 → `UPDATE` → shows 9999 inside transaction → `ROLLBACK` → 3000 again. | Atomicity + undo log: uncommitted change is undone. |
| **A trigger** | Showcase **Section C2** (status log row appears) and **C3** (audit JSON row); or `SHOW CREATE TRIGGER trg_award_after_insert;` | 14 triggers: status history, derived conflict flag, reviewer ownership, score/amount/quota guards, audit trail. |
| **Constraint rejecting bad data** | In a query tab run: `UPDATE review_score SET score = 150 WHERE review_id = 1 AND criterion_id = 1;` → red `ERROR 1644: Score is outside the allowed range…` (max 100). Data unchanged. | Trigger validates score against `cycle_criterion.max_score`. |
| **Stored procedure** | `SHOW CREATE PROCEDURE sp_allocate_scholarships;` or look in Navigator → Stored Procedures. For a guard test: `CALL sp_allocate_scholarships(12, @n);` → red error "not ready for award allocation" (cycle 12 is draft). | 3 business procedures: submit, allocate, disburse. **Do not** call allocation on cycle 9 during the demo without resetting (it would award 3 students). |
| **A SQL query** | Open `sql/10_analytical_queries.sql`, select Q1 or Q4, `Ctrl+Enter`. Fallback: open `evidence/queries_output.txt`. | 10 queries using CTE, `DENSE_RANK`, `WITH ROLLUP`, `GROUP_CONCAT`, window `AVG`, anti-join. |
| **Concurrency / over-award / isolation** | In PowerShell: `python experiments\concurrency\run_concurrency.py` (~35 s) then open `evidence/concurrency_demo.log`. | T1: `ERROR 1062` duplicate key saved the race. T2: naive **6 awards / 30000** vs fixed **3 / 15000**. T3: RC sees changes/phantoms; RR doesn't; SERIALIZABLE gives `ERROR 1205`. |
| **Security / roles** | `SHOW GRANTS FOR 's20243120001'@'localhost';` and `SHOW GRANTS FOR 'rev_li'@'localhost';`. Then use the **student / reviewer connections** (below). | 5 roles, least privilege; views filter by `USER()` because MySQL has no native RLS; base tables denied; reviewer INSERTs are limited to own assignments by triggers; `conflict_flag` is derived by trigger. |
| **SQL injection** | In the **student connection** run the safe `CALL`s below; then run the unsafe payload in your **root/admin** tab. | Safe proc = 1 non-PII row for `'MAGAR'`, 0 rows for empty/short input or payload; student calling unsafe proc → `execute command denied`; as root/admin, unsafe leaks all 80 emails/phones. |
| **Indexing / optimization** | Open `evidence/index_bench_results.md` (headline table). In Workbench: Showcase **Section E** or `SHOW INDEX FROM application;`. | BQ1 9.66 → 0.16 ms (59×), BQ2 14.70 → 0.31 ms (48×), BQ4 139 → 32.4 ms (4.3×); two candidate indexes rejected because measured no gain. |
| **Recovery** | Open `evidence/recovery_demo.log`. Optional live: `python experiments\recovery\run_recovery.py` (~10 s; it drops and then restores `scholarship_db`, cleaning up after itself). | R1: killing a session with an open transaction rolls back via undo log. R2: full backup + binlog replay P0→P1 recovers committed changes after `DROP DATABASE`. |
| **Enough sample data?** | Showcase **Section A** counts. | 80 students, 320 term records, 53 applications, 102 assignments, 99 reviews, 198 scores, 25 awards, 43 disbursements. |
| **What did the app do?** | Be honest: the brief marks the application layer optional; the project is a complete database layer — procedures, triggers, views, roles — and injection is demonstrated at the procedure/CLI level. | — |

---

## 4. Student / reviewer / finance connections in Workbench

The restricted views filter rows by the **MySQL login**, so to see row-level security you must
connect as that user (root sees everything).

1. In Workbench click **`+`** (MySQL Connections):
   - Connection Name: `Student - Krishna`
   - Hostname `127.0.0.1`, Port `3306`, Username **`s20243120001`**, Password **`Student@123`**
   - Default Schema: `scholarship_db`
   - **Test Connection** → OK → open it.
2. In the new connection's query tab:

```sql
-- works: only Krishna's 4 applications (ids 1, 16, 27, 46)
SELECT * FROM v_student_own_applications;

-- works: own documents only
SELECT * FROM v_student_own_documents;

-- works: the one open cycle
SELECT * FROM v_open_cycles;

-- DENIED (red error 1142): base tables are not granted
SELECT * FROM student;
SELECT * FROM application;

-- SQL injection demo (payload = x%' OR '1'='1' -- )
CALL sp_find_student_safe('MAGAR');                         -- 1 row: id, name, dept_id (no email/phone)
CALL sp_find_student_safe('');                              -- 0 rows (empty/short input ignored)
CALL sp_find_student_safe('x%'' OR ''1''=''1'' -- ');       -- 0 rows (safe)
CALL sp_find_student_unsafe('MAGAR');                       -- ERROR: execute command denied
```

Now switch to the **root / admin_app** query tab (DBA demo only) to show why the unsafe
pattern is dangerous:

```sql
CALL sp_find_student_unsafe('MAGAR');                       -- 1 row (includes email, phone)
CALL sp_find_student_unsafe('x%'' OR ''1''=''1'' -- ');     -- 80 rows LEAKED (unsafe concatenation)
```

Other demo logins (create connections the same way):

| Connection | Username | Password | Try this |
|---|---|---|---|
| Reviewer | `rev_li` | `Reviewer@123` | `SELECT * FROM v_reviewer_assignments;` (own 9 only) and `SELECT * FROM v_reviewer_scores;` (own 18) then `SELECT COUNT(*) FROM review;` → denied; `INSERT INTO review ... assignment 100` → trigger error "only review their own assignments" |
| Committee | `com_wang` | `Committee@123` | `SELECT * FROM v_application_summary;` (53 rows) then `SELECT * FROM student;` → denied; `UPDATE review_assignment SET conflict_flag = 0 WHERE assignment_id = 86;` → denied |
| Finance | `fin_zhao` | `Finance@123` | `SELECT * FROM v_finance_awards;` (25 rows) then `SELECT * FROM student;` → denied |
| Admin | `admin_app` | `Admin@123` | full access inside `scholarship_db` only (can run the DBA-only unsafe injection demo) |

All demo accounts are `@localhost`; avoid typing your `root` password on the projector.

---

## 5. Suggested 10-minute live demo flow

Prepare 4 windows **before** the session:
1. MySQL Workbench — root connection with `sql/12_demo_showcase.sql` open.
2. PowerShell in the project folder with `MYSQL_PWD` already set (run the command once beforehand or keep it ready).
3. `evidence/concurrency_demo.log` and `evidence/index_bench_results.md` open in tabs (fallback if projector/shell fails).
4. `README.md` open at the requirements checklist.

| Time | Show | How |
|---|---|---|
| 0:00–1:00 | Overview + schema + row counts | Workbench Schemas tree + showcase **Section A**. Mention the 20 tables / 50+ rows. |
| 1:00–2:30 | Design: normalization & derived data | Showcase **Section B** (criteria rows, scores rows, GPA function result, ranking of cycle 9). Optionally `Reverse Engineer` EER. Point out the conflict-flagged review excluded from app 43's score. |
| 2:30–4:00 | ACID + triggers | Showcase **Section C1** (`ROLLBACK`), **C2** (status log), **C3** (audit JSON). Then run the one bad-score `UPDATE` to show a trigger rejecting data. |
| 4:00–5:30 | Concurrency race | Run `python experiments\concurrency\run_concurrency.py` (or show log). Highlight **ERROR 1062**, naive **6/30000** vs fixed **3/15000**, then the RC/RR/SERIALIZABLE lines. |
| 5:30–7:00 | Security + injection | Student connection: own-only view → base table denied → safe proc returns 1 non-PII row, 0 for empty/payload → unsafe call denied. Reviewer connection: own views work, base review table denied, foreign INSERT rejected by trigger. Root tab: unsafe proc leaks 80 rows. |
| 7:00–8:00 | Query + optimization | Show 1–2 queries from `10_analytical_queries.sql` (Q1 ranking, Q4 department/term totals) and the benchmark table in `evidence/index_bench_results.md`. |
| 8:00–9:00 | Recovery | Show `evidence/recovery_demo.log` (R1 crash rollback, R2 backup + binlog PITR). Run the recovery script if the teacher wants live proof. |
| 9:00–10:00 | Wrap-up | 49/49 functional checks passed (`evidence/functional_tests.log`), `99_verify.sql` object counts, requirements checklist. |

### Answers to likely questions
- **Why MySQL?** Runs locally on the lab machine; InnoDB gives transactions, row locks, crash recovery and binlog; CHECK constraints and window functions are supported since 8.0.
- **Row-level security?** MySQL has no native RLS; implemented with views that map `USER()` to `app_account`, view-only reads for restricted roles, and BEFORE INSERT/UPDATE triggers for reviewer writes and the derived `conflict_flag`.
- **Can a reviewer write for an assignment that is not theirs?** No. Reviewers have INSERT-only grants on `review` / `review_score`; `trg_review_before_insert` and the score triggers compare the row's reviewer against the caller's `app_account` mapping and reject anything else. They also have no base-table `SELECT` on those tables; own rows are read through `v_reviewer_assignments` / `v_reviewer_scores`.
- **Why is cycle 9's second candidate 92.80 instead of 92?** One of its two reviewers is from the same department; the trigger set `conflict_flag = 1`, and the score view excludes flagged reviews.
- **Why does the project have no UI?** Optional in the brief; the marks focus on design, SQL, concurrency, security and optimization.
- **How do you reset after experiments?** Run `.\run_all.ps1` (rebuilds the seed state).

---

## 6. If something goes wrong on the spot

- `Can't connect` / password error → check the connection uses `root` and the password; Run `MySQL80` service is running (`services.msc`).
- `SELECT command denied` in Workbench root tab → you're actually on the student connection tab; switch tabs.
- Index or new view not listed → right-click **Schemas → Refresh All**.
- Python command fails (`MYSQL_PWD` not set) → set `$env:MYSQL_PWD = "<root password>"` in that PowerShell window first.
- Concurrency script is slow → it sleeps on purpose (~35 s total). Do not close the window while two sessions are running.
- No time for the live script → open the pre-captured `evidence/concurrency_demo.log`, `evidence/recovery_demo.log`, `evidence/index_bench_results.md`.
- You accidentally ran the allocation on cycle 9 or another write demo → run `.\run_all.ps1` to restore the clean seed state.
