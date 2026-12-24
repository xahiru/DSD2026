-- T2 - quota race, NAIVE allocation, SESSION A (committee member A).
-- No lock is taken on the scholarship_cycle row. Session A reads
-- awarded_count = 0 from its snapshot and awards the top 3 candidates
-- (application ids 42, 43, 44). The trigger's quota check is a snapshot
-- read too, so it sees 0, 1, 2 rows while inserting - all below quota 3.
USE scholarship_db;

START TRANSACTION;

SELECT COUNT(*) AS a_sees_awarded_before
  FROM award
 WHERE cycle_id = 9 AND status <> 'cancelled';

DO SLEEP(3);  -- both sessions read the counter before either writes

INSERT INTO award (application_id, cycle_id, rank_no, amount, status, approved_by)
SELECT application_id, 9, rank_no, 5000.00, 'approved', 'com_wang'
  FROM v_cycle_ranking
 WHERE cycle_id = 9
   AND application_id IN (42, 43, 44);

COMMIT;

SELECT 'SESSION A COMMITTED' AS result;
