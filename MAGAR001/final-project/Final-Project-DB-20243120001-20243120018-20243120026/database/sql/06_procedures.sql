-- =====================================================================
-- File    : 06_procedures.sql
-- Purpose : Business logic stored procedures.
--   sp_submit_application   - validates and submits an application (ACID)
--   sp_allocate_scholarships- ranks candidates and creates awards (ACID,
--                             row lock on the cycle prevents over-awarding)
--   sp_disburse_award       - pays an installment of an approved award
-- =====================================================================

USE scholarship_db;

DROP PROCEDURE IF EXISTS sp_submit_application;
DROP PROCEDURE IF EXISTS sp_allocate_scholarships;
DROP PROCEDURE IF EXISTS sp_disburse_award;

DELIMITER $$

-- ---------------------------------------------------------------------
-- Submit an application for a student.
-- Checks: active student, open cycle, time window, eligibility (GPA,
-- credits, family income), no duplicate. Inserts the application and its
-- documents atomically. Returns the new application id in p_application_id.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_submit_application(
  IN  p_student_id     VARCHAR(11),
  IN  p_cycle_id       INT,
  IN  p_statement      TEXT,
  IN  p_family_income  DECIMAL(10,2),
  IN  p_transcript_ref VARCHAR(255),
  IN  p_income_ref     VARCHAR(255),
  OUT p_application_id INT
)
BEGIN
  DECLARE v_open         DATETIME;
  DECLARE v_deadline     DATETIME;
  DECLARE v_min_gpa      DECIMAL(3,2);
  DECLARE v_min_credits  SMALLINT UNSIGNED;
  DECLARE v_max_income   DECIMAL(10,2);
  DECLARE v_gpa          DECIMAL(4,2);
  DECLARE v_credits      INT;
  DECLARE v_caller_student VARCHAR(11);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  -- Students may submit only for themselves. Admin/DBA callers have no
  -- student mapping in app_account and are still allowed.
  SELECT acc.student_id INTO v_caller_student
    FROM app_account acc
   WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
     AND acc.role_name = 'student'
     AND acc.is_active = TRUE;

  IF v_caller_student IS NOT NULL AND v_caller_student <> p_student_id THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Students may only submit their own application';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM student
                  WHERE student_id = p_student_id AND status = 'active') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student not found or not active';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM scholarship_cycle
                  WHERE cycle_id = p_cycle_id AND status = 'open') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship cycle is not open for applications';
  END IF;

  SELECT open_date, deadline, min_gpa, min_credits, max_family_income
    INTO v_open, v_deadline, v_min_gpa, v_min_credits, v_max_income
    FROM scholarship_cycle
   WHERE cycle_id = p_cycle_id;

  IF NOW() < v_open OR NOW() > v_deadline THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application window is closed';
  END IF;

  IF p_family_income IS NULL OR p_family_income < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Family income must be a non-negative number';
  END IF;

  SET v_gpa = fn_cumulative_gpa(p_student_id);
  SET v_credits = fn_earned_credits(p_student_id);

  IF v_gpa < v_min_gpa THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cumulative GPA is below the cycle requirement';
  END IF;

  IF v_credits < v_min_credits THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Earned credits are below the cycle requirement';
  END IF;

  IF v_max_income IS NOT NULL AND p_family_income > v_max_income THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Family income exceeds the cycle limit';
  END IF;

  IF EXISTS (SELECT 1 FROM application
              WHERE student_id = p_student_id AND cycle_id = p_cycle_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Duplicate application for this cycle';
  END IF;

  INSERT INTO application (student_id, cycle_id, statement, family_income, status, submitted_at)
  VALUES (p_student_id, p_cycle_id, p_statement, p_family_income, 'submitted', NOW());

  SET p_application_id = LAST_INSERT_ID();

  INSERT INTO application_document (application_id, doc_type, file_ref, uploaded_at)
  VALUES (p_application_id, 'transcript', p_transcript_ref, NOW());

  IF p_income_ref IS NOT NULL THEN
    INSERT INTO application_document (application_id, doc_type, file_ref, uploaded_at)
    VALUES (p_application_id, 'income_certificate', p_income_ref, NOW());
  END IF;

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- Allocate awards for a cycle.
-- The SELECT ... FOR UPDATE on the cycle row serialises concurrent
-- calls: the second caller waits, then sees the awards already created
-- and does not exceed the quota.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_allocate_scholarships(
  IN  p_cycle_id      INT,
  OUT p_awarded_count INT
)
BEGIN
  DECLARE v_status    VARCHAR(20);
  DECLARE v_quota     SMALLINT UNSIGNED;
  DECLARE v_amount    DECIMAL(10,2);
  DECLARE v_already   SMALLINT UNSIGNED;
  DECLARE v_remaining SMALLINT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT status, quota, award_amount
    INTO v_status, v_quota, v_amount
    FROM scholarship_cycle
   WHERE cycle_id = p_cycle_id
     FOR UPDATE;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship cycle not found';
  END IF;

  IF v_status NOT IN ('reviewing', 'closed') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cycle is not ready for award allocation';
  END IF;

  SELECT COUNT(*) INTO v_already
    FROM award
   WHERE cycle_id = p_cycle_id AND status <> 'cancelled';

  SET v_remaining = v_quota - v_already;
  SET p_awarded_count = 0;

  IF v_remaining > 0 THEN
    INSERT INTO award (application_id, cycle_id, rank_no, amount, status, approved_by)
    SELECT t.application_id,
           p_cycle_id,
           v_already + t.rn,
           v_amount,
           'approved',
           SUBSTRING_INDEX(USER(), '@', 1)
      FROM (
            SELECT r.application_id,
                   ROW_NUMBER() OVER (ORDER BY r.final_score DESC, r.application_id) AS rn
              FROM v_cycle_ranking r
             WHERE r.cycle_id = p_cycle_id
               AND NOT EXISTS (SELECT 1 FROM award aw
                                WHERE aw.application_id = r.application_id)
           ) t
     WHERE t.rn <= v_remaining;

    SET p_awarded_count = ROW_COUNT();

    UPDATE application a
      JOIN award aw ON aw.application_id = a.application_id
       SET a.status = 'awarded'
     WHERE aw.cycle_id = p_cycle_id
       AND a.status <> 'awarded';
  END IF;

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- Pay an installment for an approved award.
-- Locks the award row, rejects over-payment, inserts the disbursement
-- and marks the award 'disbursed' when fully paid.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_disburse_award(
  IN  p_award_id        INT,
  IN  p_amount          DECIMAL(10,2),
  IN  p_method          VARCHAR(20),
  IN  p_reference_no    VARCHAR(40),
  OUT p_disbursement_id INT
)
BEGIN
  DECLARE v_award_amount DECIMAL(10,2);
  DECLARE v_award_status VARCHAR(20);
  DECLARE v_committed    DECIMAL(10,2) DEFAULT 0.00;
  DECLARE v_next_inst    TINYINT UNSIGNED;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT amount, status
    INTO v_award_amount, v_award_status
    FROM award
   WHERE award_id = p_award_id
     FOR UPDATE;

  IF v_award_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Award not found';
  END IF;

  IF v_award_status <> 'approved' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an approved award can be disbursed';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Disbursement amount must be positive';
  END IF;

  SELECT COALESCE(SUM(amount), 0)
    INTO v_committed
    FROM disbursement
   WHERE award_id = p_award_id
     AND status IN ('paid', 'scheduled');

  IF v_committed + p_amount > v_award_amount THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Disbursement exceeds the remaining award balance';
  END IF;

  SELECT COALESCE(MAX(installment_no), 0) + 1
    INTO v_next_inst
    FROM disbursement
   WHERE award_id = p_award_id;

  INSERT INTO disbursement
    (award_id, installment_no, amount, method, reference_no, scheduled_date, paid_date, status)
  VALUES
    (p_award_id, v_next_inst, p_amount, p_method, p_reference_no, CURDATE(), CURDATE(), 'paid');

  SET p_disbursement_id = LAST_INSERT_ID();

  IF v_committed + p_amount = v_award_amount THEN
    UPDATE award SET status = 'disbursed' WHERE award_id = p_award_id;
  END IF;

  COMMIT;
END$$

DELIMITER ;
