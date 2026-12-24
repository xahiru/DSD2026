-- =====================================================================
-- File    : 05_views_functions.sql
-- Purpose : Helper functions + views.
--           * derived values (GPA, credits, weighted score, ranking)
--           * finance / assignment summaries
--           * row-level restricted views used by the security section
-- =====================================================================

USE scholarship_db;

DROP FUNCTION IF EXISTS fn_cumulative_gpa;
DROP FUNCTION IF EXISTS fn_earned_credits;
DROP FUNCTION IF EXISTS fn_application_score;

DELIMITER $$

-- Credit-weighted cumulative GPA of a student (0.00 when no records).
CREATE FUNCTION fn_cumulative_gpa(p_student_id VARCHAR(11))
RETURNS DECIMAL(4,2)
READS SQL DATA
BEGIN
  DECLARE v_gpa DECIMAL(4,2);
  SELECT COALESCE(SUM(gpa * credits_attempted) / NULLIF(SUM(credits_attempted), 0), 0.00)
    INTO v_gpa
    FROM student_term_record
   WHERE student_id = p_student_id;
  RETURN v_gpa;
END$$

-- Total credits earned by a student.
CREATE FUNCTION fn_earned_credits(p_student_id VARCHAR(11))
RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v_credits INT;
  SELECT COALESCE(SUM(credits_earned), 0) INTO v_credits
    FROM student_term_record
   WHERE student_id = p_student_id;
  RETURN v_credits;
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- v_student_gpa : student + derived cumulative GPA / credits
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_student_gpa AS
SELECT s.student_id,
       s.full_name,
       s.dept_id,
       s.status,
       fn_cumulative_gpa(s.student_id) AS cgpa,
       fn_earned_credits(s.student_id) AS credits_earned
  FROM student s;

-- ---------------------------------------------------------------------
-- v_application_score : weighted final score of every reviewed application.
--   review total = SUM(score / max_score * weight) * 100 / SUM(weight)
--   final score  = AVG(review total) over non-conflicting reviews
--   Conflict-flagged assignments and missing reviews are excluded.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_application_score AS
SELECT ra.application_id,
       COUNT(DISTINCT r.review_id) AS review_count,
       ROUND(AVG(rt.review_total), 2) AS final_score
  FROM review_assignment ra
  JOIN review r ON r.assignment_id = ra.assignment_id
  JOIN (
        SELECT rs.review_id,
               SUM(rs.score / cc.max_score * cc.weight) * 100 / SUM(cc.weight) AS review_total
          FROM review_score rs
          JOIN cycle_criterion cc ON cc.criterion_id = rs.criterion_id
         GROUP BY rs.review_id
       ) rt ON rt.review_id = r.review_id
 WHERE ra.conflict_flag = FALSE
 GROUP BY ra.application_id;

-- ---------------------------------------------------------------------
-- v_application_summary : application + student + scholarship + score
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_application_summary AS
SELECT a.application_id,
       a.student_id,
       s.full_name      AS student_name,
       d.dept_name,
       c.cycle_id,
       sc.scholarship_name,
       t.term_name,
       a.status,
       a.family_income,
       a.submitted_at,
       COALESCE(sc_res.review_count, 0) AS review_count,
       sc_res.final_score
  FROM application a
  JOIN student s ON s.student_id = a.student_id
  JOIN department d ON d.dept_id = s.dept_id
  JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  JOIN academic_term t ON t.term_id = c.term_id
  LEFT JOIN v_application_score sc_res ON sc_res.application_id = a.application_id;

-- ---------------------------------------------------------------------
-- v_cycle_ranking : ranking of reviewed applications inside each cycle
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_cycle_ranking AS
SELECT a.cycle_id,
       s.application_id,
       a.student_id,
       st.full_name AS student_name,
       s.review_count,
       s.final_score,
       DENSE_RANK() OVER (PARTITION BY a.cycle_id ORDER BY s.final_score DESC) AS rank_no
  FROM v_application_score s
  JOIN application a ON a.application_id = s.application_id
  JOIN student st ON st.student_id = a.student_id;

-- ---------------------------------------------------------------------
-- v_cycle_eligibility : academically eligible active students per cycle
--   (family-income rule is checked at submission time because income is
--    declared inside each application).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_cycle_eligibility AS
SELECT c.cycle_id,
       g.student_id,
       g.full_name,
       g.cgpa,
       g.credits_earned
  FROM scholarship_cycle c
  JOIN v_student_gpa g ON g.status = 'active'
 WHERE g.cgpa >= c.min_gpa
   AND g.credits_earned >= c.min_credits;

-- ---------------------------------------------------------------------
-- v_open_cycles : public information for students (open cycles only)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_open_cycles AS
SELECT c.cycle_id,
       sc.scholarship_code,
       sc.scholarship_name,
       cat.category_name,
       t.term_name,
       c.quota,
       c.award_amount,
       c.min_gpa,
       c.min_credits,
       c.max_family_income,
       c.open_date,
       c.deadline,
       c.status
  FROM scholarship_cycle c
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  JOIN scholarship_category cat ON cat.category_id = sc.category_id
  JOIN academic_term t ON t.term_id = c.term_id
 WHERE c.status = 'open';

-- ---------------------------------------------------------------------
-- v_finance_awards : award + student + payment totals
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_finance_awards AS
SELECT aw.award_id,
       aw.application_id,
       a.student_id,
       s.full_name AS student_name,
       aw.cycle_id,
       sc.scholarship_name,
       t.term_name,
       aw.rank_no,
       aw.amount,
       COALESCE(SUM(CASE WHEN d.status = 'paid' THEN d.amount ELSE 0 END), 0) AS paid_total,
       COALESCE(SUM(CASE WHEN d.status IN ('paid', 'scheduled') THEN d.amount ELSE 0 END), 0) AS committed_total,
       aw.amount - COALESCE(SUM(CASE WHEN d.status IN ('paid', 'scheduled') THEN d.amount ELSE 0 END), 0) AS remaining_amount,
       aw.status,
       aw.awarded_at,
       aw.approved_by
  FROM award aw
  JOIN application a ON a.application_id = aw.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN scholarship_cycle c ON c.cycle_id = aw.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  JOIN academic_term t ON t.term_id = c.term_id
  LEFT JOIN disbursement d ON d.award_id = aw.award_id
 GROUP BY aw.award_id, aw.application_id, a.student_id, s.full_name, aw.cycle_id,
          sc.scholarship_name, t.term_name, aw.rank_no, aw.amount, aw.status,
          aw.awarded_at, aw.approved_by;

-- ---------------------------------------------------------------------
-- v_assignment_details : reviewer assignments with applicant basics
--   (committee view: no contact details, no family income)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_assignment_details AS
SELECT ra.assignment_id,
       ra.reviewer_id,
       rv.full_name AS reviewer_name,
       ra.application_id,
       a.student_id,
       s.full_name AS student_name,
       d.dept_name AS student_dept,
       sc.scholarship_name,
       a.cycle_id,
       c.deadline,
       ra.assigned_at,
       ra.due_date,
       ra.status AS assignment_status,
       ra.conflict_flag,
       r.review_id,
       r.recommendation,
       r.submitted_at AS review_submitted_at
  FROM review_assignment ra
  JOIN reviewer rv ON rv.reviewer_id = ra.reviewer_id
  JOIN application a ON a.application_id = ra.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN department d ON d.dept_id = s.dept_id
  JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  LEFT JOIN review r ON r.assignment_id = ra.assignment_id;

-- ---------------------------------------------------------------------
-- Row-level restricted views (security section)
-- USER() returns the MySQL login of the client, so each user only sees
-- the rows mapped to their account in app_account.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_student_own_applications AS
SELECT a.application_id,
       a.student_id,
       a.cycle_id,
       sc.scholarship_name,
       t.term_name,
       a.statement,
       a.family_income,
       a.status,
       a.submitted_at
  FROM application a
  JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  JOIN academic_term t ON t.term_id = c.term_id
 WHERE a.student_id = (
       SELECT acc.student_id
         FROM app_account acc
        WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
          AND acc.role_name = 'student'
          AND acc.is_active = TRUE
       );

CREATE OR REPLACE VIEW v_student_own_documents AS
SELECT ad.doc_id,
       ad.application_id,
       ad.doc_type,
       ad.file_ref,
       ad.uploaded_at,
       ad.verification_status,
       ad.verified_at
  FROM application_document ad
  JOIN application a ON a.application_id = ad.application_id
 WHERE a.student_id = (
       SELECT acc.student_id
         FROM app_account acc
        WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
          AND acc.role_name = 'student'
          AND acc.is_active = TRUE
       );

CREATE OR REPLACE VIEW v_reviewer_assignments AS
SELECT ra.assignment_id,
       ra.application_id,
       s.full_name AS student_name,
       d.dept_name AS student_dept,
       sc.scholarship_name,
       a.cycle_id,
       c.deadline,
       ra.assigned_at,
       ra.due_date,
       ra.status AS assignment_status,
       ra.conflict_flag,
       r.review_id,
       r.recommendation,
       r.submitted_at AS review_submitted_at
  FROM review_assignment ra
  JOIN application a ON a.application_id = ra.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN department d ON d.dept_id = s.dept_id
  JOIN scholarship_cycle c ON c.cycle_id = a.cycle_id
  JOIN scholarship sc ON sc.scholarship_id = c.scholarship_id
  LEFT JOIN review r ON r.assignment_id = ra.assignment_id
 WHERE ra.reviewer_id = (
       SELECT acc.reviewer_id
         FROM app_account acc
        WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
          AND acc.role_name = 'reviewer'
          AND acc.is_active = TRUE
       );

-- ---------------------------------------------------------------------
-- v_reviewer_scores : own review scores only. Reviewers have no direct
--   SELECT on the base review / review_score tables; this view is their
--   read path after inserting reviews and scores for their assignments.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_reviewer_scores AS
SELECT rs.review_id,
       ra.assignment_id,
       ra.application_id,
       rs.criterion_id,
       cc.criterion_name,
       cc.weight,
       cc.max_score,
       rs.score
  FROM review_score rs
  JOIN review r ON r.review_id = rs.review_id
  JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
  JOIN cycle_criterion cc ON cc.criterion_id = rs.criterion_id
 WHERE ra.reviewer_id = (
       SELECT acc.reviewer_id
         FROM app_account acc
        WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
          AND acc.role_name = 'reviewer'
          AND acc.is_active = TRUE
       );

-- ---------------------------------------------------------------------
-- fn_application_score : convenience wrapper around v_application_score
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE FUNCTION fn_application_score(p_application_id INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
  DECLARE v_score DECIMAL(5,2);
  SELECT final_score INTO v_score
    FROM v_application_score
   WHERE application_id = p_application_id;
  RETURN COALESCE(v_score, 0.00);
END$$
DELIMITER ;
