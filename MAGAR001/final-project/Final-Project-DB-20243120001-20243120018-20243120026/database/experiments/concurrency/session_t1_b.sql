-- T1 - duplicate submission race, SESSION B (starts 0.5 s after A).
-- Its duplicate check still sees 0 rows (A is not committed yet), so it
-- reaches the INSERT. InnoDB blocks it on the unique index until A commits,
-- then rejects it with ERROR 1062 (duplicate key).
USE scholarship_db;

START TRANSACTION;

SELECT COUNT(*) AS b_sees_existing_applications
  FROM application
 WHERE student_id = '20243120001' AND cycle_id = 11;

SELECT SLEEP(3.2) AS b_delay_before_insert;

INSERT INTO application (student_id, cycle_id, statement, family_income, status, submitted_at)
VALUES ('20243120001', 11, 'Concurrent submission from session B', 15000, 'submitted', NOW());

COMMIT;

SELECT 'SESSION B COMMITTED' AS result;
