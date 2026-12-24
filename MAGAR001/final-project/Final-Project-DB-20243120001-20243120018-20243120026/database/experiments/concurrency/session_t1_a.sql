-- T1 - duplicate submission race, SESSION A (wins the race).
-- Both sessions run the same application-level check ("has this student
-- already applied?") before inserting. A commits first; B is blocked on
-- the UNIQUE(student_id, cycle_id) index and then fails with a duplicate
-- key error, so exactly one application survives.
USE scholarship_db;

START TRANSACTION;

SELECT COUNT(*) AS a_sees_existing_applications
  FROM application
 WHERE student_id = '20243120001' AND cycle_id = 11;

SELECT SLEEP(3) AS a_delay_before_insert;

INSERT INTO application (student_id, cycle_id, statement, family_income, status, submitted_at)
VALUES ('20243120001', 11, 'Concurrent submission from session A', 15000, 'submitted', NOW());

-- keep the transaction open after the insert so session B's INSERT
-- arrives while A holds the unique-key lock, and waits for A to commit
SELECT SLEEP(2) AS a_delay_after_insert;

COMMIT;

SELECT 'SESSION A COMMITTED' AS result;
