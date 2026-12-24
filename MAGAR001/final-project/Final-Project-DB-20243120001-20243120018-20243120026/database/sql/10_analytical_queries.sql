-- =====================================================================
-- File    : 10_analytical_queries.sql
-- Purpose : 10 reporting / analytical queries (requirement: 8+).
--   Q1  Cycle ranking with weighted scores          (CTE + DENSE_RANK)
--   Q2  Quota utilisation per cycle                 (LEFT JOIN + aggregate)
--   Q3  Eligible students who did not apply         (NOT EXISTS)
--   Q4  Award totals by department and term         (WITH ROLLUP)
--   Q5  Reviewer workload                           (conditional COUNT)
--   Q6  Application funnel per cycle                (conditional SUM)
--   Q7  Documents still pending verification        (TIMESTAMPDIFF)
--   Q8  Students awarded in more than one term      (HAVING + GROUP_CONCAT)
--   Q9  Department success rate vs overall average  (window AVG OVER)
--   Q10 Conflict-of-interest flagged assignments    (join filter)
-- =====================================================================

USE scholarship_db;

-- ---------------------------------------------------------------------
-- Q1: Rank applications of cycles 9 and 10 by weighted final score.
--     Weighted review total = SUM(score/max_score*weight)*100/SUM(weight),
--     conflict-flagged assignments are ignored.
-- ---------------------------------------------------------------------
WITH review_totals AS (
  SELECT r.review_id,
         ra.application_id,
         SUM(rs.score / cc.max_score * cc.weight) * 100 / SUM(cc.weight) AS review_total
    FROM review r
    JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
    JOIN review_score rs ON rs.review_id = r.review_id
    JOIN cycle_criterion cc ON cc.criterion_id = rs.criterion_id
   WHERE ra.conflict_flag = FALSE
   GROUP BY r.review_id, ra.application_id
),
app_scores AS (
  SELECT application_id,
         COUNT(*) AS review_count,
         ROUND(AVG(review_total), 2) AS final_score
    FROM review_totals
   GROUP BY application_id
)
SELECT a.cycle_id,
       sc.scholarship_name,
       ap.application_id,
       s.full_name AS student_name,
       ap.review_count,
       ap.final_score,
       DENSE_RANK() OVER (PARTITION BY a.cycle_id ORDER BY ap.final_score DESC) AS rank_no
  FROM app_scores ap
  JOIN application a ON a.application_id = ap.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
 WHERE a.cycle_id IN (9, 10)
 ORDER BY a.cycle_id, rank_no, ap.application_id;

-- ---------------------------------------------------------------------
-- Q2: Quota utilisation of every cycle that reached the award stage.
-- ---------------------------------------------------------------------
SELECT c.cycle_id,
       sc.scholarship_name,
       t.term_name,
       c.quota,
       c.award_amount,
       COUNT(aw.award_id) AS awards_given,
       COALESCE(SUM(aw.amount), 0) AS total_awarded,
       ROUND(COUNT(aw.award_id) * 100.0 / c.quota, 1) AS quota_used_pct
  FROM scholarship_cycle c
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  JOIN academic_term t ON t.term_id = c.term_id
  LEFT JOIN award aw ON aw.cycle_id = c.cycle_id AND aw.status <> 'cancelled'
 WHERE c.status IN ('completed', 'reviewing', 'closed')
 GROUP BY c.cycle_id, sc.scholarship_name, t.term_name, c.quota, c.award_amount
 ORDER BY quota_used_pct, c.cycle_id;

-- ---------------------------------------------------------------------
-- Q3: Students academically eligible for the open cycle 11 who have not
--     applied yet (recruitment list for the student affairs office).
-- ---------------------------------------------------------------------
SELECT g.student_id,
       g.full_name,
       d.dept_name,
       g.cgpa,
       g.credits_earned
  FROM v_cycle_eligibility g
  JOIN student s ON s.student_id = g.student_id
  JOIN department d ON d.dept_id = s.dept_id
 WHERE g.cycle_id = 11
   AND NOT EXISTS (
         SELECT 1 FROM application a
          WHERE a.student_id = g.student_id AND a.cycle_id = g.cycle_id
       )
 ORDER BY g.cgpa DESC, g.student_id;

-- ---------------------------------------------------------------------
-- Q4: Total award amount per department and term, with subtotals and a
--     grand total (WITH ROLLUP).
-- ---------------------------------------------------------------------
SELECT COALESCE(d.dept_name, 'ALL DEPARTMENTS') AS dept_name,
       COALESCE(t.term_name, 'ALL TERMS') AS term_name,
       COUNT(*) AS awards,
       SUM(aw.amount) AS total_amount
  FROM award aw
  JOIN application a ON a.application_id = aw.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN department d ON d.dept_id = s.dept_id
  JOIN scholarship_cycle c ON c.cycle_id = aw.cycle_id
  JOIN academic_term t ON t.term_id = c.term_id
 WHERE aw.status <> 'cancelled'
 GROUP BY d.dept_name, t.term_name WITH ROLLUP;

-- ---------------------------------------------------------------------
-- Q5: Reviewer workload: assignments, completed, pending and conflicts.
-- ---------------------------------------------------------------------
SELECT rv.reviewer_id,
       rv.full_name AS reviewer_name,
       d.dept_name,
       rv.max_load,
       COUNT(ra.assignment_id) AS assignments,
       SUM(ra.status = 'completed') AS completed,
       SUM(ra.status <> 'completed') AS pending,
       SUM(ra.conflict_flag) AS flagged
  FROM reviewer rv
  JOIN department d ON d.dept_id = rv.dept_id
  LEFT JOIN review_assignment ra ON ra.reviewer_id = rv.reviewer_id
 GROUP BY rv.reviewer_id, rv.full_name, d.dept_name, rv.max_load
 ORDER BY assignments DESC, rv.reviewer_id;

-- ---------------------------------------------------------------------
-- Q6: Application funnel per cycle: submitted, under review, awarded,
--     rejected and the success rate.
-- ---------------------------------------------------------------------
SELECT c.cycle_id,
       sc.scholarship_name,
       t.term_name,
       COUNT(a.application_id) AS applications,
       SUM(a.status = 'submitted') AS submitted,
       SUM(a.status = 'under_review') AS under_review,
       SUM(a.status = 'awarded') AS awarded,
       SUM(a.status = 'rejected') AS rejected,
       ROUND(SUM(a.status = 'awarded') * 100.0 / COUNT(a.application_id), 1) AS success_rate_pct
  FROM scholarship_cycle c
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  JOIN academic_term t ON t.term_id = c.term_id
  LEFT JOIN application a ON a.cycle_id = c.cycle_id
 GROUP BY c.cycle_id, sc.scholarship_name, t.term_name
HAVING COUNT(a.application_id) > 0
 ORDER BY c.cycle_id;

-- ---------------------------------------------------------------------
-- Q7: Documents still waiting for verification, oldest first.
-- ---------------------------------------------------------------------
SELECT a.application_id,
       s.full_name AS student_name,
       sc.scholarship_name,
       ad.doc_type,
       ad.uploaded_at,
       TIMESTAMPDIFF(DAY, ad.uploaded_at, NOW()) AS days_waiting
  FROM application_document ad
  JOIN application a ON a.application_id = ad.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
 WHERE ad.verification_status = 'pending'
 ORDER BY days_waiting DESC, a.application_id, ad.doc_id;

-- ---------------------------------------------------------------------
-- Q8: Students who received an award in more than one academic term.
-- ---------------------------------------------------------------------
SELECT s.student_id,
       s.full_name,
       COUNT(DISTINCT c.term_id) AS terms_awarded,
       COUNT(*) AS award_count,
       SUM(aw.amount) AS total_amount,
       GROUP_CONCAT(DISTINCT t.term_name ORDER BY t.term_name SEPARATOR ', ') AS terms
  FROM award aw
  JOIN application a ON a.application_id = aw.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN scholarship_cycle c ON c.cycle_id = aw.cycle_id
  JOIN academic_term t ON t.term_id = c.term_id
 WHERE aw.status <> 'cancelled'
 GROUP BY s.student_id, s.full_name
HAVING COUNT(DISTINCT c.term_id) >= 2
 ORDER BY terms_awarded DESC, total_amount DESC;

-- ---------------------------------------------------------------------
-- Q9: Success rate per department on decided applications (awarded or
--     rejected), compared with the overall average (window function).
-- ---------------------------------------------------------------------
WITH dept_stats AS (
  SELECT d.dept_name,
         COUNT(*) AS decided_applications,
         SUM(a.status = 'awarded') AS awards,
         ROUND(SUM(a.status = 'awarded') * 100.0 / COUNT(*), 1) AS success_rate_pct
    FROM application a
    JOIN student s ON s.student_id = a.student_id
    JOIN department d ON d.dept_id = s.dept_id
   WHERE a.status IN ('awarded', 'rejected')
   GROUP BY d.dept_name
)
SELECT dept_name,
       decided_applications,
       awards,
       success_rate_pct,
       ROUND(AVG(success_rate_pct) OVER (), 1) AS overall_avg_pct,
       ROUND(success_rate_pct - AVG(success_rate_pct) OVER (), 1) AS diff_from_avg
  FROM dept_stats
 ORDER BY success_rate_pct DESC, dept_name;

-- ---------------------------------------------------------------------
-- Q10: Review assignments flagged as conflict of interest
--      (reviewer belongs to the applicant's department).
-- ---------------------------------------------------------------------
SELECT ra.assignment_id,
       rv.full_name AS reviewer_name,
       rd.dept_name AS reviewer_dept,
       s.full_name AS student_name,
       sd.dept_name AS student_dept,
       sc.scholarship_name,
       ra.status AS assignment_status,
       ra.conflict_flag
  FROM review_assignment ra
  JOIN reviewer rv ON rv.reviewer_id = ra.reviewer_id
  JOIN department rd ON rd.dept_id = rv.dept_id
  JOIN application a ON a.application_id = ra.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN department sd ON sd.dept_id = s.dept_id
  JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
 WHERE ra.conflict_flag = TRUE
 ORDER BY ra.assignment_id;
