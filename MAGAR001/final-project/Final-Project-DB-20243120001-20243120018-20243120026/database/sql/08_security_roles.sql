-- =====================================================================
-- File    : 08_security_roles.sql
-- Purpose : Role based access control (least privilege).
--   role_student   : own applications/documents (views), own-row submit, safe search
--   role_reviewer  : own assignments/scores (views), INSERT-only scoring (trigger-guarded)
--   role_committee : review/selection management, no student contact data
--   role_finance   : awards and payments only
--   role_admin     : full control of the application schema
--   Demo logins (password in README) are mapped in app_account.
-- =====================================================================

USE scholarship_db;

-- Remove previous demo users / roles so the script can be re-run --------
DROP USER IF EXISTS 's20243120001'@'localhost';
DROP USER IF EXISTS 's20243120018'@'localhost';
DROP USER IF EXISTS 'rev_li'@'localhost';
DROP USER IF EXISTS 'com_wang'@'localhost';
DROP USER IF EXISTS 'fin_zhao'@'localhost';
DROP USER IF EXISTS 'admin_app'@'localhost';
DROP ROLE IF EXISTS role_student, role_reviewer, role_committee, role_finance, role_admin;

CREATE ROLE role_student, role_reviewer, role_committee, role_finance, role_admin;

-- ---------------------------------------------------------------------
-- role_student
-- ---------------------------------------------------------------------
GRANT SELECT ON scholarship_db.v_open_cycles              TO role_student;
GRANT SELECT ON scholarship_db.v_student_own_applications TO role_student;
GRANT SELECT ON scholarship_db.v_student_own_documents    TO role_student;
GRANT EXECUTE ON PROCEDURE scholarship_db.sp_submit_application TO role_student;

-- ---------------------------------------------------------------------
-- role_reviewer
--   Own assignments / own scores via views only. Writes are INSERT-only
--   on review + review_score; the BEFORE INSERT triggers verify that the
--   target assignment belongs to this caller's app_account mapping.
-- ---------------------------------------------------------------------
GRANT SELECT ON scholarship_db.v_reviewer_assignments TO role_reviewer;
GRANT SELECT ON scholarship_db.v_reviewer_scores      TO role_reviewer;
GRANT SELECT ON scholarship_db.cycle_criterion        TO role_reviewer;
GRANT INSERT ON scholarship_db.review                   TO role_reviewer;
GRANT INSERT ON scholarship_db.review_score             TO role_reviewer;

-- ---------------------------------------------------------------------
-- role_committee
-- ---------------------------------------------------------------------
GRANT SELECT ON scholarship_db.v_application_summary TO role_committee;
GRANT SELECT ON scholarship_db.v_cycle_ranking       TO role_committee;
GRANT SELECT ON scholarship_db.v_assignment_details  TO role_committee;
GRANT SELECT ON scholarship_db.v_cycle_eligibility   TO role_committee;
GRANT SELECT ON scholarship_db.application_status_log TO role_committee;
GRANT SELECT ON scholarship_db.audit_log             TO role_committee;
GRANT SELECT ON scholarship_db.faculty               TO role_committee;
GRANT SELECT ON scholarship_db.department            TO role_committee;
GRANT SELECT ON scholarship_db.academic_term         TO role_committee;
GRANT SELECT ON scholarship_db.scholarship_category  TO role_committee;
GRANT SELECT ON scholarship_db.scholarship           TO role_committee;
GRANT SELECT, UPDATE ON scholarship_db.scholarship_cycle TO role_committee;
GRANT SELECT, INSERT, UPDATE, DELETE ON scholarship_db.cycle_criterion TO role_committee;
-- Assignments: insert new ones; update only status / due date.
-- conflict_flag is derived by a trigger and is not directly updatable.
GRANT SELECT, INSERT ON scholarship_db.review_assignment TO role_committee;
GRANT UPDATE (status, due_date) ON scholarship_db.review_assignment TO role_committee;
GRANT SELECT ON scholarship_db.application_document  TO role_committee;
GRANT UPDATE (verification_status, verified_by, verified_at)
  ON scholarship_db.application_document TO role_committee;
GRANT UPDATE (status) ON scholarship_db.application  TO role_committee;
GRANT EXECUTE ON PROCEDURE scholarship_db.sp_allocate_scholarships TO role_committee;

-- ---------------------------------------------------------------------
-- role_finance
-- ---------------------------------------------------------------------
GRANT SELECT ON scholarship_db.v_finance_awards TO role_finance;
GRANT SELECT ON scholarship_db.disbursement     TO role_finance;
GRANT EXECUTE ON PROCEDURE scholarship_db.sp_disburse_award TO role_finance;

-- ---------------------------------------------------------------------
-- role_admin
-- ---------------------------------------------------------------------
GRANT ALL PRIVILEGES ON scholarship_db.* TO role_admin;

-- ---------------------------------------------------------------------
-- Demo users (one per role) ------------------------------------------
-- ---------------------------------------------------------------------
CREATE USER 's20243120001'@'localhost' IDENTIFIED BY 'Student@123';
CREATE USER 's20243120018'@'localhost' IDENTIFIED BY 'Student@123';
CREATE USER 'rev_li'@'localhost'       IDENTIFIED BY 'Reviewer@123';
CREATE USER 'com_wang'@'localhost'     IDENTIFIED BY 'Committee@123';
CREATE USER 'fin_zhao'@'localhost'     IDENTIFIED BY 'Finance@123';
CREATE USER 'admin_app'@'localhost'    IDENTIFIED BY 'Admin@123';

GRANT role_student   TO 's20243120001'@'localhost', 's20243120018'@'localhost';
GRANT role_reviewer  TO 'rev_li'@'localhost';
GRANT role_committee TO 'com_wang'@'localhost';
GRANT role_finance   TO 'fin_zhao'@'localhost';
GRANT role_admin     TO 'admin_app'@'localhost';

SET DEFAULT ROLE ALL TO 's20243120001'@'localhost';
SET DEFAULT ROLE ALL TO 's20243120018'@'localhost';
SET DEFAULT ROLE ALL TO 'rev_li'@'localhost';
SET DEFAULT ROLE ALL TO 'com_wang'@'localhost';
SET DEFAULT ROLE ALL TO 'fin_zhao'@'localhost';
SET DEFAULT ROLE ALL TO 'admin_app'@'localhost';
