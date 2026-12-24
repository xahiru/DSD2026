-- T2 - quota race, NAIVE allocation, SESSION B (committee member B).
-- B also reads awarded_count = 0 from its own snapshot and awards the next
-- three candidates of its stale shortlist (application ids 45, 46, 47).
-- The writes are disjoint, so no row lock conflicts, and the trigger's
-- snapshot read never sees A's uncommitted awards. Both commit:
-- 6 awards are created for a quota of 3  ->  OVER-AWARD.
USE scholarship_db;

START TRANSACTION;

SELECT COUNT(*) AS b_sees_awarded_before
  FROM award
 WHERE cycle_id = 9 AND status <> 'cancelled';

DO SLEEP(3);  -- both sessions read the counter before either writes

INSERT INTO award (application_id, cycle_id, rank_no, amount, status, approved_by)
SELECT application_id, 9, rank_no, 5000.00, 'approved', 'com_wang'
  FROM v_cycle_ranking
 WHERE cycle_id = 9
   AND application_id IN (45, 46, 47);

COMMIT;

SELECT 'SESSION B COMMITTED' AS result;
