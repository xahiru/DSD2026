-- =====================================================================
-- File    : 07_triggers.sql
-- Purpose : Data-integrity and auditing triggers.
--   1. application      : status history log (insert + status change)
--   2. review_assignment: conflict-of-interest flag derived on insert/update
--   3. review           : active reviewers may only review own assignments;
--                         the insert marks its assignment completed
--   4. review_score     : score bounds, cycle match and own-review check
--   5. award            : amount / quota guards + audit trail
--   6. disbursement     : cannot exceed the awarded amount
-- =====================================================================

USE scholarship_db;

DROP TRIGGER IF EXISTS trg_application_after_insert;
DROP TRIGGER IF EXISTS trg_application_after_update;
DROP TRIGGER IF EXISTS trg_assignment_before_insert;
DROP TRIGGER IF EXISTS trg_assignment_before_update;
DROP TRIGGER IF EXISTS trg_review_before_insert;
DROP TRIGGER IF EXISTS trg_review_score_before_insert;
DROP TRIGGER IF EXISTS trg_review_score_before_update;
DROP TRIGGER IF EXISTS trg_review_after_insert;
DROP TRIGGER IF EXISTS trg_award_before_insert;
DROP TRIGGER IF EXISTS trg_award_before_update;
DROP TRIGGER IF EXISTS trg_award_after_insert;
DROP TRIGGER IF EXISTS trg_award_after_update;
DROP TRIGGER IF EXISTS trg_award_after_delete;
DROP TRIGGER IF EXISTS trg_disbursement_before_insert;

DELIMITER $$

-- ---------------------------------------------------------------------
-- 1. application : write the first entry of the status history
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_application_after_insert
AFTER INSERT ON application
FOR EACH ROW
BEGIN
  INSERT INTO application_status_log
    (application_id, old_status, new_status, changed_by, note)
  VALUES
    (NEW.application_id, NULL, NEW.status, SUBSTRING_INDEX(USER(), '@', 1),
     'Application created');
END$$

-- ---------------------------------------------------------------------
-- 1b. application : log every status change
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_application_after_update
AFTER UPDATE ON application
FOR EACH ROW
BEGIN
  IF OLD.status <> NEW.status THEN
    INSERT INTO application_status_log
      (application_id, old_status, new_status, changed_by, note)
    VALUES
      (NEW.application_id, OLD.status, NEW.status, SUBSTRING_INDEX(USER(), '@', 1),
       'Status changed');
  END IF;
END$$

-- ---------------------------------------------------------------------
-- 2. review_assignment : flag reviewers from the applicant's department
--    (the assignment is kept for transparency, but the conflict flag
--    makes v_application_score ignore that review)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_assignment_before_insert
BEFORE INSERT ON review_assignment
FOR EACH ROW
BEGIN
  DECLARE v_reviewer_dept INT;
  DECLARE v_student_dept  INT;

  SELECT dept_id INTO v_reviewer_dept
    FROM reviewer WHERE reviewer_id = NEW.reviewer_id;

  SELECT s.dept_id INTO v_student_dept
    FROM application a
    JOIN student s ON s.student_id = a.student_id
   WHERE a.application_id = NEW.application_id;

  SET NEW.conflict_flag = (v_reviewer_dept = v_student_dept);
END$$

-- ---------------------------------------------------------------------
-- 2b. review_assignment : conflict_flag is a derived attribute. Recompute
--     it on every UPDATE so it cannot be cleared manually (for example by
--     a committee member trying to allow a same-department review).
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_assignment_before_update
BEFORE UPDATE ON review_assignment
FOR EACH ROW
BEGIN
  DECLARE v_reviewer_dept INT;
  DECLARE v_student_dept  INT;

  SELECT dept_id INTO v_reviewer_dept
    FROM reviewer WHERE reviewer_id = NEW.reviewer_id;

  SELECT s.dept_id INTO v_student_dept
    FROM application a
    JOIN student s ON s.student_id = a.student_id
   WHERE a.application_id = NEW.application_id;

  SET NEW.conflict_flag = (v_reviewer_dept = v_student_dept);
END$$

-- ---------------------------------------------------------------------
-- 3. review_score : score range + criterion must belong to the cycle
--    + an active reviewer caller may only score their own review
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_review_score_before_insert
BEFORE INSERT ON review_score
FOR EACH ROW
BEGIN
  DECLARE v_max_score    DECIMAL(5,2);
  DECLARE v_crit_cycle   INT;
  DECLARE v_app_cycle    INT;
  DECLARE v_owner        INT;
  DECLARE v_caller       INT;

  SELECT acc.reviewer_id INTO v_caller
    FROM app_account acc
   WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
     AND acc.role_name = 'reviewer'
     AND acc.is_active = TRUE;

  SELECT cc.max_score, cc.cycle_id INTO v_max_score, v_crit_cycle
    FROM cycle_criterion cc WHERE cc.criterion_id = NEW.criterion_id;

  SELECT ra.reviewer_id, a.cycle_id INTO v_owner, v_app_cycle
    FROM review r
    JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
    JOIN application a ON a.application_id = ra.application_id
   WHERE r.review_id = NEW.review_id;

  IF v_caller IS NOT NULL AND (v_owner IS NULL OR v_owner <> v_caller) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Reviewers may only score their own reviews';
  END IF;

  IF v_crit_cycle IS NULL OR v_app_cycle IS NULL OR v_crit_cycle <> v_app_cycle THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Criterion does not belong to the application cycle';
  END IF;

  IF NEW.score < 0 OR NEW.score > v_max_score THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Score is outside the allowed range for this criterion';
  END IF;
END$$

CREATE TRIGGER trg_review_score_before_update
BEFORE UPDATE ON review_score
FOR EACH ROW
BEGIN
  DECLARE v_max_score    DECIMAL(5,2);
  DECLARE v_crit_cycle   INT;
  DECLARE v_app_cycle    INT;
  DECLARE v_owner        INT;
  DECLARE v_caller       INT;

  SELECT acc.reviewer_id INTO v_caller
    FROM app_account acc
   WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
     AND acc.role_name = 'reviewer'
     AND acc.is_active = TRUE;

  SELECT cc.max_score, cc.cycle_id INTO v_max_score, v_crit_cycle
    FROM cycle_criterion cc WHERE cc.criterion_id = NEW.criterion_id;

  SELECT ra.reviewer_id, a.cycle_id INTO v_owner, v_app_cycle
    FROM review r
    JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
    JOIN application a ON a.application_id = ra.application_id
   WHERE r.review_id = NEW.review_id;

  IF v_caller IS NOT NULL AND (v_owner IS NULL OR v_owner <> v_caller) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Reviewers may only score their own reviews';
  END IF;

  IF v_crit_cycle IS NULL OR v_app_cycle IS NULL OR v_crit_cycle <> v_app_cycle THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Criterion does not belong to the application cycle';
  END IF;

  IF NEW.score < 0 OR NEW.score > v_max_score THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Score is outside the allowed range for this criterion';
  END IF;
END$$

-- ---------------------------------------------------------------------
-- 4. review : an active reviewer caller may only review own assignments;
--    a submitted review then completes its assignment
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_review_before_insert
BEFORE INSERT ON review
FOR EACH ROW
BEGIN
  DECLARE v_owner  INT;
  DECLARE v_caller INT;

  SELECT acc.reviewer_id INTO v_caller
    FROM app_account acc
   WHERE acc.db_username = SUBSTRING_INDEX(USER(), '@', 1)
     AND acc.role_name = 'reviewer'
     AND acc.is_active = TRUE;

  IF v_caller IS NOT NULL THEN
    SELECT reviewer_id INTO v_owner
      FROM review_assignment
     WHERE assignment_id = NEW.assignment_id;

    IF v_owner IS NULL OR v_owner <> v_caller THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reviewers may only review their own assignments';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_review_after_insert
AFTER INSERT ON review
FOR EACH ROW
BEGIN
  UPDATE review_assignment
     SET status = 'completed'
   WHERE assignment_id = NEW.assignment_id;
END$$

-- ---------------------------------------------------------------------
-- 5. award : validate amount, cycle membership and remaining quota
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_award_before_insert
BEFORE INSERT ON award
FOR EACH ROW
BEGIN
  DECLARE v_cycle_amount DECIMAL(10,2);
  DECLARE v_quota        SMALLINT UNSIGNED;
  DECLARE v_app_cycle    INT;
  DECLARE v_active       SMALLINT UNSIGNED;

  SELECT award_amount, quota INTO v_cycle_amount, v_quota
    FROM scholarship_cycle WHERE cycle_id = NEW.cycle_id;

  IF v_cycle_amount IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship cycle not found';
  END IF;

  SELECT cycle_id INTO v_app_cycle
    FROM application WHERE application_id = NEW.application_id;

  IF v_app_cycle IS NULL OR v_app_cycle <> NEW.cycle_id THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Application does not belong to this cycle';
  END IF;

  IF NEW.amount > v_cycle_amount THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Award amount exceeds the cycle award amount';
  END IF;

  IF NEW.status <> 'cancelled' THEN
    SELECT COUNT(*) INTO v_active
      FROM award
     WHERE cycle_id = NEW.cycle_id AND status <> 'cancelled';
    IF v_active >= v_quota THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quota exceeded for this scholarship cycle';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_award_before_update
BEFORE UPDATE ON award
FOR EACH ROW
BEGIN
  DECLARE v_cycle_amount DECIMAL(10,2);
  DECLARE v_quota        SMALLINT UNSIGNED;
  DECLARE v_active       SMALLINT UNSIGNED;

  SELECT award_amount, quota INTO v_cycle_amount, v_quota
    FROM scholarship_cycle WHERE cycle_id = NEW.cycle_id;

  IF NEW.amount > v_cycle_amount THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Award amount exceeds the cycle award amount';
  END IF;

  -- re-activating a cancelled award must respect the quota again
  IF NEW.status <> 'cancelled' AND OLD.status = 'cancelled' THEN
    SELECT COUNT(*) INTO v_active
      FROM award
     WHERE cycle_id = NEW.cycle_id
       AND status <> 'cancelled'
       AND award_id <> NEW.award_id;
    IF v_active >= v_quota THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quota exceeded for this scholarship cycle';
    END IF;
  END IF;
END$$

-- ---------------------------------------------------------------------
-- 5b. award : audit trail (INSERT / UPDATE / DELETE)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_award_after_insert
AFTER INSERT ON award
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (table_name, record_pk, action, old_value, new_value, changed_by)
  VALUES ('award', NEW.award_id, 'INSERT', NULL,
          JSON_OBJECT('award_id', NEW.award_id, 'application_id', NEW.application_id,
                      'cycle_id', NEW.cycle_id, 'rank_no', NEW.rank_no,
                      'amount', NEW.amount, 'status', NEW.status,
                      'approved_by', NEW.approved_by),
          SUBSTRING_INDEX(USER(), '@', 1));
END$$

CREATE TRIGGER trg_award_after_update
AFTER UPDATE ON award
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (table_name, record_pk, action, old_value, new_value, changed_by)
  VALUES ('award', NEW.award_id, 'UPDATE',
          JSON_OBJECT('award_id', OLD.award_id, 'application_id', OLD.application_id,
                      'cycle_id', OLD.cycle_id, 'rank_no', OLD.rank_no,
                      'amount', OLD.amount, 'status', OLD.status,
                      'approved_by', OLD.approved_by),
          JSON_OBJECT('award_id', NEW.award_id, 'application_id', NEW.application_id,
                      'cycle_id', NEW.cycle_id, 'rank_no', NEW.rank_no,
                      'amount', NEW.amount, 'status', NEW.status,
                      'approved_by', NEW.approved_by),
          SUBSTRING_INDEX(USER(), '@', 1));
END$$

CREATE TRIGGER trg_award_after_delete
AFTER DELETE ON award
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (table_name, record_pk, action, old_value, new_value, changed_by)
  VALUES ('award', OLD.award_id, 'DELETE',
          JSON_OBJECT('award_id', OLD.award_id, 'application_id', OLD.application_id,
                      'cycle_id', OLD.cycle_id, 'rank_no', OLD.rank_no,
                      'amount', OLD.amount, 'status', OLD.status,
                      'approved_by', OLD.approved_by),
          NULL,
          SUBSTRING_INDEX(USER(), '@', 1));
END$$

-- ---------------------------------------------------------------------
-- 6. disbursement : total paid/scheduled may not exceed the award amount
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_disbursement_before_insert
BEFORE INSERT ON disbursement
FOR EACH ROW
BEGIN
  DECLARE v_award_amount DECIMAL(10,2);
  DECLARE v_award_status VARCHAR(20);
  DECLARE v_committed    DECIMAL(10,2);

  SELECT amount, status INTO v_award_amount, v_award_status
    FROM award WHERE award_id = NEW.award_id;

  IF v_award_amount IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Award not found';
  END IF;

  IF v_award_status NOT IN ('approved', 'disbursed') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Disbursement requires an approved award';
  END IF;

  IF NEW.status <> 'failed' THEN
    SELECT COALESCE(SUM(amount), 0) INTO v_committed
      FROM disbursement
     WHERE award_id = NEW.award_id
       AND status IN ('paid', 'scheduled');
    IF v_committed + NEW.amount > v_award_amount THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Total disbursements exceed the award amount';
    END IF;
  END IF;
END$$

DELIMITER ;
