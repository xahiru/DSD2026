-- =====================================================================
-- File    : 99_verify.sql
-- Purpose : Sanity checks after building the database.
--           Every integrity check should return 0 rows (or the expected
--           count shown in the comment).
-- =====================================================================

USE scholarship_db;

-- 1. Object counts ------------------------------------------------------
SELECT 'base tables' AS object, COUNT(*) AS actual, '20' AS expected
  FROM information_schema.tables
 WHERE table_schema = 'scholarship_db' AND table_type = 'BASE TABLE'
UNION ALL
SELECT 'views', COUNT(*), '12'
  FROM information_schema.views WHERE table_schema = 'scholarship_db'
UNION ALL
SELECT 'triggers', COUNT(*), '14'
  FROM information_schema.triggers WHERE trigger_schema = 'scholarship_db'
UNION ALL
SELECT 'routines (functions + procedures)', COUNT(*), '8'
  FROM information_schema.routines WHERE routine_schema = 'scholarship_db'
UNION ALL
SELECT 'secondary indexes', COUNT(DISTINCT index_name), '4'
  FROM information_schema.statistics
 WHERE table_schema = 'scholarship_db' AND index_name LIKE 'idx_%'
UNION ALL
SELECT 'roles', COUNT(*), '5'
  FROM mysql.user WHERE user LIKE 'role\_%'
UNION ALL
SELECT 'demo users', COUNT(*), '6'
  FROM mysql.user WHERE user IN ('s20243120001','s20243120018','rev_li','com_wang','fin_zhao','admin_app');

-- 2. Seed row counts (50+ records per major table) ----------------------
SELECT 'student' AS table_name, COUNT(*) AS rows_count FROM student
UNION ALL SELECT 'student_term_record', COUNT(*) FROM student_term_record
UNION ALL SELECT 'application', COUNT(*) FROM application
UNION ALL SELECT 'application_document', COUNT(*) FROM application_document
UNION ALL SELECT 'application_status_log', COUNT(*) FROM application_status_log
UNION ALL SELECT 'review_assignment', COUNT(*) FROM review_assignment
UNION ALL SELECT 'review', COUNT(*) FROM review
UNION ALL SELECT 'review_score', COUNT(*) FROM review_score
UNION ALL SELECT 'award', COUNT(*) FROM award
UNION ALL SELECT 'disbursement', COUNT(*) FROM disbursement
UNION ALL SELECT 'audit_log', COUNT(*) FROM audit_log;

-- 3. Integrity checks: all of these must return 0 rows ------------------

-- 3a. no cycle gives more active awards than its quota
SELECT 'award quota violated' AS check_name, c.cycle_id, c.quota, COUNT(aw.award_id) AS active_awards
  FROM scholarship_cycle c
  JOIN award aw ON aw.cycle_id = c.cycle_id AND aw.status <> 'cancelled'
 GROUP BY c.cycle_id, c.quota
HAVING COUNT(aw.award_id) > c.quota;

-- 3b. total paid/scheduled disbursements never exceed the award amount
SELECT 'disbursement overpaid' AS check_name, aw.award_id, aw.amount, SUM(d.amount) AS committed
  FROM award aw
  JOIN disbursement d ON d.award_id = aw.award_id AND d.status IN ('paid', 'scheduled')
 GROUP BY aw.award_id, aw.amount
HAVING SUM(d.amount) > aw.amount;

-- 3c. no review score above its criterion maximum
SELECT 'score above max' AS check_name, rs.review_id, rs.criterion_id, rs.score, cc.max_score
  FROM review_score rs
  JOIN cycle_criterion cc ON cc.criterion_id = rs.criterion_id
 WHERE rs.score > cc.max_score;

-- 3d. every score criterion belongs to the cycle of its application
SELECT 'score criterion wrong cycle' AS check_name, rs.review_id, rs.criterion_id, a.cycle_id
  FROM review_score rs
  JOIN review r ON r.review_id = rs.review_id
  JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
  JOIN application a ON a.application_id = ra.application_id
  JOIN cycle_criterion cc ON cc.criterion_id = rs.criterion_id
 WHERE cc.cycle_id <> a.cycle_id;

-- 3e. every conflict-flagged assignment really is same-department
SELECT 'conflict flag mismatch' AS check_name, ra.assignment_id
  FROM review_assignment ra
  JOIN reviewer rv ON rv.reviewer_id = ra.reviewer_id
  JOIN application a ON a.application_id = ra.application_id
  JOIN student s ON s.student_id = a.student_id
 WHERE ra.conflict_flag <> (rv.dept_id = s.dept_id);

-- 3f. every award application belongs to the award cycle
SELECT 'award cycle mismatch' AS check_name, aw.award_id, aw.cycle_id, a.cycle_id AS application_cycle
  FROM award aw
  JOIN application a ON a.application_id = aw.application_id
 WHERE aw.cycle_id <> a.cycle_id;

-- 3g. one student applies only once per cycle (expected: 0 rows)
SELECT 'duplicate application' AS check_name, student_id, cycle_id, COUNT(*) AS n
  FROM application
 GROUP BY student_id, cycle_id
HAVING COUNT(*) > 1;

-- 3h. status history exists for every application (expected: 0 rows)
SELECT 'application without status log' AS check_name, a.application_id
  FROM application a
 WHERE NOT EXISTS (SELECT 1 FROM application_status_log l WHERE l.application_id = a.application_id);

-- 4. Cycle 9 is ready for the quota-race demo (quota 3, 6 reviewed, 0 awards)
SELECT c.cycle_id, c.quota, c.status,
       (SELECT COUNT(*) FROM award aw WHERE aw.cycle_id = c.cycle_id) AS awards,
       (SELECT COUNT(*) FROM v_application_score s JOIN application a2 ON a2.application_id = s.application_id
         WHERE a2.cycle_id = c.cycle_id) AS reviewed_applications
  FROM scholarship_cycle c
 WHERE c.cycle_id = 9;

-- 5. Open cycle 11 is visible and Krishna is eligible (1 row expected) ----
SELECT student_id, full_name, cgpa, credits_earned
  FROM v_cycle_eligibility
 WHERE cycle_id = 11 AND student_id = '20243120001';
