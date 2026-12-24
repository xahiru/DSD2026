-- =====================================================================
-- File    : 12_demo_showcase.sql
-- Purpose : Safe, read-only / rolled-back demo script for MySQL Workbench.
--           Open in Workbench, choose Query -> Execute SQL Script
--           (or highlight a section and press Ctrl+Enter).
--           It does NOT permanently change any data.
-- =====================================================================

USE scholarship_db;

-- =====================================================================
-- A. WHAT IS IN THE DATABASE (schema, tables, objects)
-- =====================================================================
SHOW TABLES;

SELECT 'base tables' AS item, COUNT(*) AS value
  FROM information_schema.tables
 WHERE table_schema = 'scholarship_db' AND table_type = 'BASE TABLE'
UNION ALL
SELECT 'views', COUNT(*) FROM information_schema.views WHERE table_schema = 'scholarship_db'
UNION ALL
SELECT 'triggers', COUNT(*) FROM information_schema.triggers WHERE trigger_schema = 'scholarship_db'
UNION ALL
SELECT 'procedures + functions', COUNT(*) FROM information_schema.routines WHERE routine_schema = 'scholarship_db'
UNION ALL
SELECT 'students', COUNT(*) FROM student
UNION ALL
SELECT 'term records', COUNT(*) FROM student_term_record
UNION ALL
SELECT 'applications', COUNT(*) FROM application
UNION ALL
SELECT 'review assignments', COUNT(*) FROM review_assignment
UNION ALL
SELECT 'reviews', COUNT(*) FROM review
UNION ALL
SELECT 'review scores', COUNT(*) FROM review_score
UNION ALL
SELECT 'awards', COUNT(*) FROM award
UNION ALL
SELECT 'disbursements', COUNT(*) FROM disbursement;

SELECT trigger_name, action_timing, event_manipulation, event_object_table
  FROM information_schema.triggers
 WHERE trigger_schema = 'scholarship_db'
 ORDER BY trigger_name;

-- =====================================================================
-- B. DESIGN: normalization + derived values (no stored duplicates)
-- =====================================================================
-- One row per criterion (no criterion1/criterion2 columns) and one row
-- per score per review (no score1/score2 columns):
SELECT * FROM cycle_criterion WHERE cycle_id = 9;
SELECT rs.review_id, rs.criterion_id, rs.score
  FROM review_score rs JOIN review r ON r.review_id = rs.review_id
  JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
 WHERE ra.application_id = 42
 ORDER BY rs.criterion_id;

-- Cumulative GPA / credits are derived on demand, never stored:
SELECT s.student_id, s.full_name, g.cgpa, g.credits_earned
  FROM v_student_gpa g JOIN student s ON s.student_id = g.student_id
 WHERE s.student_id IN ('20243120001', '20243120018', '20243120026');

-- Weighted final score + dense rank of the 6 reviewed candidates of cycle 9:
SELECT cycle_id, rank_no, application_id, student_id, student_name, review_count, final_score
  FROM v_cycle_ranking
 WHERE cycle_id = 9
 ORDER BY rank_no;

-- Note application 43: 2 reviews exist, but one reviewer is from the same
-- department (conflict flag) so only 1 valid review counts and the score
-- is 92.80 instead of the intended 92.00.
SELECT ra.assignment_id,
       rv.full_name AS reviewer_name, rd.dept_name AS reviewer_dept,
       s.full_name AS student_name,   sd.dept_name AS student_dept,
       ra.status AS assignment_status, ra.conflict_flag
  FROM review_assignment ra
  JOIN reviewer rv ON rv.reviewer_id = ra.reviewer_id
  JOIN department rd ON rd.dept_id = rv.dept_id
  JOIN application a ON a.application_id = ra.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN department sd ON sd.dept_id = s.dept_id
 WHERE ra.application_id = 43;

-- =====================================================================
-- C. ACID TRANSACTION + TRIGGERS  (everything here is rolled back)
-- =====================================================================
-- C1. Atomicity / ROLLBACK: change is visible inside the transaction,
--     then undone by ROLLBACK.
START TRANSACTION;
SELECT default_amount AS before_update
  FROM scholarship_category WHERE category_id = 1;
UPDATE scholarship_category SET default_amount = 9999.00 WHERE category_id = 1;
SELECT default_amount AS inside_transaction
  FROM scholarship_category WHERE category_id = 1;
ROLLBACK;
SELECT default_amount AS after_rollback
  FROM scholarship_category WHERE category_id = 1;

-- C2. Status-log trigger: committee changes an application status and a
--     history row is written automatically. Rolled back afterwards.
START TRANSACTION;
UPDATE application SET status = 'shortlisted' WHERE application_id = 52;
SELECT old_status, new_status, changed_by, note
  FROM application_status_log
 WHERE application_id = 52
 ORDER BY log_id DESC
 LIMIT 1;
ROLLBACK;

-- C3. Audit trigger: award status change writes old/new JSON to audit_log.
START TRANSACTION;
UPDATE award SET status = 'pending' WHERE award_id = 1;
SELECT table_name, record_pk, action,
       JSON_EXTRACT(old_value, '$.status') AS old_status,
       JSON_EXTRACT(new_value, '$.status') AS new_status,
       changed_by
  FROM audit_log
 ORDER BY log_id DESC
 LIMIT 1;
ROLLBACK;

-- =====================================================================
-- D. MONEY: award totals, paid so far and remaining balance
-- =====================================================================
SELECT award_id, student_name, scholarship_name, term_name, amount,
       paid_total, committed_total, remaining_amount, status
  FROM v_finance_awards
 WHERE cycle_id = 7
 ORDER BY rank_no;

-- =====================================================================
-- E. INDEXES (what exists; performance proof is in evidence/index_bench_results.md)
-- =====================================================================
SHOW INDEX FROM application;
SHOW INDEX FROM student;
SHOW INDEX FROM review_assignment;
SHOW INDEX FROM application_document;

-- Small live EXPLAIN (the seed tables are small, so the optimizer may
-- still choose a scan here; the large-scale proof is in the benchmark):
EXPLAIN ANALYZE
SELECT application_id, student_id, submitted_at
  FROM application
 WHERE cycle_id = 3 AND status = 'under_review'
 ORDER BY submitted_at DESC
 LIMIT 20;
