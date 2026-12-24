-- =====================================================================
-- Scholarship Application & Selection Management System
-- File    : 01_schema.sql
-- Purpose : Create the database and all tables with primary keys,
--           foreign keys, unique constraints and CHECK constraints.
-- DBMS    : MySQL 8.0 (InnoDB, utf8mb4)
-- Run     : mysql -u root -p < sql/01_schema.sql
-- =====================================================================

DROP DATABASE IF EXISTS scholarship_db;
CREATE DATABASE scholarship_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
USE scholarship_db;

-- ---------------------------------------------------------------------
-- 1. faculty : academic faculties (separated from department to remove
--    the transitive dependency department -> faculty, a 3NF/BCNF fix)
-- ---------------------------------------------------------------------
CREATE TABLE faculty (
  faculty_id    INT           NOT NULL AUTO_INCREMENT,
  faculty_name  VARCHAR(80)   NOT NULL,
  PRIMARY KEY (faculty_id),
  CONSTRAINT uq_faculty_name UNIQUE (faculty_name)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 2. department : academic departments, each belongs to one faculty
-- ---------------------------------------------------------------------
CREATE TABLE department (
  dept_id     INT          NOT NULL AUTO_INCREMENT,
  dept_code   VARCHAR(10)  NOT NULL,
  dept_name   VARCHAR(80)  NOT NULL,
  faculty_id  INT          NOT NULL,
  PRIMARY KEY (dept_id),
  CONSTRAINT uq_dept_code UNIQUE (dept_code),
  CONSTRAINT uq_dept_name UNIQUE (dept_name),
  CONSTRAINT fk_dept_faculty FOREIGN KEY (faculty_id)
    REFERENCES faculty (faculty_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 3. academic_term : semesters used to schedule scholarship cycles
-- ---------------------------------------------------------------------
CREATE TABLE academic_term (
  term_id     INT          NOT NULL AUTO_INCREMENT,
  term_name   VARCHAR(30)  NOT NULL,
  start_date  DATE         NOT NULL,
  end_date    DATE         NOT NULL,
  is_current  BOOLEAN      NOT NULL DEFAULT FALSE,
  PRIMARY KEY (term_id),
  CONSTRAINT uq_term_name UNIQUE (term_name),
  CONSTRAINT chk_term_dates CHECK (start_date < end_date)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 4. student : basic student profile (PII: email, phone, dob)
--    Cumulative GPA is NOT stored here: it is derived from
--    student_term_record, so there is no update anomaly.
-- ---------------------------------------------------------------------
CREATE TABLE student (
  student_id       VARCHAR(11)  NOT NULL,
  full_name        VARCHAR(80)  NOT NULL,
  gender           ENUM('M','F') NOT NULL,
  dob              DATE         NULL,
  email            VARCHAR(100) NOT NULL,
  phone            VARCHAR(20)  NULL,
  dept_id          INT          NOT NULL,
  enrollment_year  SMALLINT     NOT NULL,
  status           ENUM('active','suspended','graduated') NOT NULL DEFAULT 'active',
  PRIMARY KEY (student_id),
  CONSTRAINT uq_student_email UNIQUE (email),
  CONSTRAINT fk_student_dept FOREIGN KEY (dept_id)
    REFERENCES department (dept_id),
  CONSTRAINT chk_student_year CHECK (enrollment_year BETWEEN 2000 AND 2035)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 5. student_term_record : one row per student per term (GPA + credits)
-- ---------------------------------------------------------------------
CREATE TABLE student_term_record (
  record_id          INT              NOT NULL AUTO_INCREMENT,
  student_id         VARCHAR(11)      NOT NULL,
  term_id            INT              NOT NULL,
  gpa                DECIMAL(3,2)     NOT NULL,
  credits_attempted  TINYINT UNSIGNED NOT NULL,
  credits_earned     TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (record_id),
  CONSTRAINT uq_record_student_term UNIQUE (student_id, term_id),
  CONSTRAINT fk_record_student FOREIGN KEY (student_id)
    REFERENCES student (student_id),
  CONSTRAINT fk_record_term FOREIGN KEY (term_id)
    REFERENCES academic_term (term_id),
  CONSTRAINT chk_record_gpa CHECK (gpa BETWEEN 0.00 AND 4.00),
  CONSTRAINT chk_record_credits CHECK (credits_earned <= credits_attempted)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 6. scholarship_category : category of award + its default amount
--    (scholarship -> category -> default_amount kept in its own table)
-- ---------------------------------------------------------------------
CREATE TABLE scholarship_category (
  category_id     INT            NOT NULL AUTO_INCREMENT,
  category_name   VARCHAR(40)    NOT NULL,
  default_amount  DECIMAL(10,2)  NOT NULL,
  PRIMARY KEY (category_id),
  CONSTRAINT uq_category_name UNIQUE (category_name),
  CONSTRAINT chk_category_amount CHECK (default_amount > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 7. scholarship : reusable definition of a scholarship programme
-- ---------------------------------------------------------------------
CREATE TABLE scholarship (
  scholarship_id    INT           NOT NULL AUTO_INCREMENT,
  scholarship_code  VARCHAR(12)   NOT NULL,
  scholarship_name  VARCHAR(100)  NOT NULL,
  category_id       INT           NOT NULL,
  sponsor           VARCHAR(80)   NULL,
  description       TEXT          NULL,
  PRIMARY KEY (scholarship_id),
  CONSTRAINT uq_scholarship_code UNIQUE (scholarship_code),
  CONSTRAINT uq_scholarship_name UNIQUE (scholarship_name),
  CONSTRAINT fk_scholarship_category FOREIGN KEY (category_id)
    REFERENCES scholarship_category (category_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 8. scholarship_cycle : one offering of a scholarship in a term.
--    Holds quota, amount, eligibility thresholds and the time window.
-- ---------------------------------------------------------------------
CREATE TABLE scholarship_cycle (
  cycle_id           INT            NOT NULL AUTO_INCREMENT,
  scholarship_id     INT            NOT NULL,
  term_id            INT            NOT NULL,
  quota              SMALLINT UNSIGNED NOT NULL,
  award_amount       DECIMAL(10,2)  NOT NULL,
  min_gpa            DECIMAL(3,2)   NOT NULL DEFAULT 0.00,
  min_credits        SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  max_family_income  DECIMAL(10,2)  NULL,
  open_date          DATETIME       NOT NULL,
  deadline           DATETIME       NOT NULL,
  status             ENUM('draft','open','closed','reviewing','completed','cancelled')
                     NOT NULL DEFAULT 'draft',
  PRIMARY KEY (cycle_id),
  CONSTRAINT uq_cycle_scholarship_term UNIQUE (scholarship_id, term_id),
  CONSTRAINT fk_cycle_scholarship FOREIGN KEY (scholarship_id)
    REFERENCES scholarship (scholarship_id),
  CONSTRAINT fk_cycle_term FOREIGN KEY (term_id)
    REFERENCES academic_term (term_id),
  CONSTRAINT chk_cycle_amount CHECK (award_amount > 0),
  CONSTRAINT chk_cycle_gpa CHECK (min_gpa BETWEEN 0.00 AND 4.00),
  CONSTRAINT chk_cycle_dates CHECK (open_date < deadline)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 9. cycle_criterion : scoring rubric of a cycle (one row per criterion)
--    Replaces repeating columns criterion1, criterion2, criterion3 (1NF)
-- ---------------------------------------------------------------------
CREATE TABLE cycle_criterion (
  criterion_id    INT              NOT NULL AUTO_INCREMENT,
  cycle_id        INT              NOT NULL,
  criterion_name  VARCHAR(60)      NOT NULL,
  weight          TINYINT UNSIGNED NOT NULL,
  max_score       SMALLINT UNSIGNED NOT NULL DEFAULT 100,
  PRIMARY KEY (criterion_id),
  CONSTRAINT uq_criterion_cycle_name UNIQUE (cycle_id, criterion_name),
  CONSTRAINT fk_criterion_cycle FOREIGN KEY (cycle_id)
    REFERENCES scholarship_cycle (cycle_id),
  CONSTRAINT chk_criterion_weight CHECK (weight BETWEEN 1 AND 100),
  CONSTRAINT chk_criterion_max CHECK (max_score > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 10. reviewer : staff members who evaluate applications
-- ---------------------------------------------------------------------
CREATE TABLE reviewer (
  reviewer_id  INT          NOT NULL AUTO_INCREMENT,
  staff_no     VARCHAR(12)  NOT NULL,
  full_name    VARCHAR(80)  NOT NULL,
  email        VARCHAR(100) NOT NULL,
  phone        VARCHAR(20)  NULL,
  dept_id      INT          NOT NULL,
  title        VARCHAR(40)  NULL,
  max_load     SMALLINT UNSIGNED NOT NULL DEFAULT 10,
  PRIMARY KEY (reviewer_id),
  CONSTRAINT uq_reviewer_staff UNIQUE (staff_no),
  CONSTRAINT uq_reviewer_email UNIQUE (email),
  CONSTRAINT fk_reviewer_dept FOREIGN KEY (dept_id)
    REFERENCES department (dept_id),
  CONSTRAINT chk_reviewer_load CHECK (max_load > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 11. application : a student's application to one scholarship cycle.
--     UNIQUE(student_id, cycle_id) = a student applies once per cycle.
-- ---------------------------------------------------------------------
CREATE TABLE application (
  application_id  INT            NOT NULL AUTO_INCREMENT,
  student_id      VARCHAR(11)    NOT NULL,
  cycle_id        INT            NOT NULL,
  statement       TEXT           NULL,
  family_income   DECIMAL(10,2)  NOT NULL,
  status          ENUM('submitted','under_review','shortlisted','awarded','rejected','withdrawn')
                  NOT NULL DEFAULT 'submitted',
  submitted_at    DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (application_id),
  CONSTRAINT uq_application_student_cycle UNIQUE (student_id, cycle_id),
  CONSTRAINT fk_application_student FOREIGN KEY (student_id)
    REFERENCES student (student_id),
  CONSTRAINT fk_application_cycle FOREIGN KEY (cycle_id)
    REFERENCES scholarship_cycle (cycle_id),
  CONSTRAINT chk_application_income CHECK (family_income >= 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 12. application_document : supporting files of an application
--     (one row per document type, not repeating columns -> 1NF)
-- ---------------------------------------------------------------------
CREATE TABLE application_document (
  doc_id               INT          NOT NULL AUTO_INCREMENT,
  application_id       INT          NOT NULL,
  doc_type             ENUM('transcript','income_certificate','recommendation','other') NOT NULL,
  file_ref             VARCHAR(255) NOT NULL,
  uploaded_at          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  verification_status  ENUM('pending','verified','rejected') NOT NULL DEFAULT 'pending',
  verified_by          VARCHAR(32)  NULL,
  verified_at          DATETIME     NULL,
  PRIMARY KEY (doc_id),
  CONSTRAINT uq_app_doc_type UNIQUE (application_id, doc_type),
  CONSTRAINT fk_app_doc_application FOREIGN KEY (application_id)
    REFERENCES application (application_id) ON DELETE CASCADE,
  CONSTRAINT chk_app_doc_verified CHECK (
    (verification_status = 'pending' AND verified_by IS NULL AND verified_at IS NULL)
    OR (verification_status <> 'pending' AND verified_by IS NOT NULL AND verified_at IS NOT NULL)
  )
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 13. application_status_log : history of status changes (audit trail)
-- ---------------------------------------------------------------------
CREATE TABLE application_status_log (
  log_id          BIGINT       NOT NULL AUTO_INCREMENT,
  application_id  INT          NOT NULL,
  old_status      VARCHAR(20)  NULL,
  new_status      VARCHAR(20)  NOT NULL,
  changed_by      VARCHAR(64)  NOT NULL,
  changed_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  note            VARCHAR(255) NULL,
  PRIMARY KEY (log_id),
  CONSTRAINT fk_status_log_application FOREIGN KEY (application_id)
    REFERENCES application (application_id) ON DELETE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 14. review_assignment : assigns a reviewer to an application (M:N)
--     conflict_flag is set automatically by a trigger when the reviewer
--     belongs to the same department as the applicant.
-- ---------------------------------------------------------------------
CREATE TABLE review_assignment (
  assignment_id   INT          NOT NULL AUTO_INCREMENT,
  reviewer_id     INT          NOT NULL,
  application_id  INT          NOT NULL,
  assigned_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  due_date        DATE         NOT NULL,
  status          ENUM('assigned','in_progress','completed','declined') NOT NULL DEFAULT 'assigned',
  conflict_flag   BOOLEAN      NOT NULL DEFAULT FALSE,
  PRIMARY KEY (assignment_id),
  CONSTRAINT uq_assignment_reviewer_application UNIQUE (reviewer_id, application_id),
  CONSTRAINT fk_assignment_reviewer FOREIGN KEY (reviewer_id)
    REFERENCES reviewer (reviewer_id),
  CONSTRAINT fk_assignment_application FOREIGN KEY (application_id)
    REFERENCES application (application_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 15. review : the completed evaluation of one assignment (1:1)
-- ---------------------------------------------------------------------
CREATE TABLE review (
  review_id       INT          NOT NULL AUTO_INCREMENT,
  assignment_id   INT          NOT NULL,
  recommendation  ENUM('award','waitlist','reject') NOT NULL,
  overall_comment VARCHAR(500) NULL,
  submitted_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (review_id),
  CONSTRAINT uq_review_assignment UNIQUE (assignment_id),
  CONSTRAINT fk_review_assignment FOREIGN KEY (assignment_id)
    REFERENCES review_assignment (assignment_id) ON DELETE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 16. review_score : one score per criterion per review.
--     Key (review_id, criterion_id) is the classic multi-valued fix:
--     replaces score1, score2, score3 columns -> 1NF / BCNF.
-- ---------------------------------------------------------------------
CREATE TABLE review_score (
  review_id     INT           NOT NULL,
  criterion_id  INT           NOT NULL,
  score         DECIMAL(5,2)  NOT NULL,
  PRIMARY KEY (review_id, criterion_id),
  CONSTRAINT fk_score_review FOREIGN KEY (review_id)
    REFERENCES review (review_id) ON DELETE CASCADE,
  CONSTRAINT fk_score_criterion FOREIGN KEY (criterion_id)
    REFERENCES cycle_criterion (criterion_id),
  CONSTRAINT chk_score_nonnegative CHECK (score >= 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 17. award : result of the selection (one award per winning application)
-- ---------------------------------------------------------------------
CREATE TABLE award (
  award_id        INT            NOT NULL AUTO_INCREMENT,
  application_id  INT            NOT NULL,
  cycle_id        INT            NOT NULL,
  rank_no         SMALLINT UNSIGNED NOT NULL,
  amount          DECIMAL(10,2)  NOT NULL,
  status          ENUM('pending','approved','disbursed','cancelled') NOT NULL DEFAULT 'pending',
  awarded_at      DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  approved_by     VARCHAR(32)    NULL,
  PRIMARY KEY (award_id),
  CONSTRAINT uq_award_application UNIQUE (application_id),
  CONSTRAINT fk_award_application FOREIGN KEY (application_id)
    REFERENCES application (application_id),
  CONSTRAINT fk_award_cycle FOREIGN KEY (cycle_id)
    REFERENCES scholarship_cycle (cycle_id),
  CONSTRAINT chk_award_rank CHECK (rank_no > 0),
  CONSTRAINT chk_award_amount CHECK (amount > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 18. disbursement : installments paid for an award.
--     Total installments may never exceed the award amount (trigger).
-- ---------------------------------------------------------------------
CREATE TABLE disbursement (
  disbursement_id  INT            NOT NULL AUTO_INCREMENT,
  award_id         INT            NOT NULL,
  installment_no   TINYINT UNSIGNED NOT NULL,
  amount           DECIMAL(10,2)  NOT NULL,
  method           ENUM('bank_transfer','cheque','cash') NOT NULL,
  reference_no     VARCHAR(40)    NOT NULL,
  scheduled_date   DATE           NOT NULL,
  paid_date        DATE           NULL,
  status           ENUM('scheduled','paid','failed') NOT NULL DEFAULT 'scheduled',
  PRIMARY KEY (disbursement_id),
  CONSTRAINT uq_disbursement_ref UNIQUE (reference_no),
  CONSTRAINT uq_disbursement_installment UNIQUE (award_id, installment_no),
  CONSTRAINT fk_disbursement_award FOREIGN KEY (award_id)
    REFERENCES award (award_id),
  CONSTRAINT chk_disbursement_amount CHECK (amount > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 19. audit_log : generic audit table written by triggers
-- ---------------------------------------------------------------------
CREATE TABLE audit_log (
  log_id      BIGINT       NOT NULL AUTO_INCREMENT,
  table_name  VARCHAR(64)  NOT NULL,
  record_pk   VARCHAR(64)  NOT NULL,
  action      ENUM('INSERT','UPDATE','DELETE') NOT NULL,
  old_value   JSON         NULL,
  new_value   JSON         NULL,
  changed_by  VARCHAR(64)  NOT NULL,
  changed_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (log_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 20. app_account : maps a MySQL login name to a business identity.
--     Used by the restricted views to implement row-level access
--     (MySQL has no native RLS, so view + CURRENT_USER() is used).
-- ---------------------------------------------------------------------
CREATE TABLE app_account (
  account_id    INT          NOT NULL AUTO_INCREMENT,
  db_username   VARCHAR(32)  NOT NULL,
  display_name  VARCHAR(80)  NOT NULL,
  role_name     ENUM('student','reviewer','committee','finance','admin') NOT NULL,
  student_id    VARCHAR(11)  NULL,
  reviewer_id   INT          NULL,
  is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
  PRIMARY KEY (account_id),
  CONSTRAINT uq_account_username UNIQUE (db_username),
  CONSTRAINT fk_account_student FOREIGN KEY (student_id)
    REFERENCES student (student_id),
  CONSTRAINT fk_account_reviewer FOREIGN KEY (reviewer_id)
    REFERENCES reviewer (reviewer_id),
  CONSTRAINT chk_account_identity CHECK (
       (role_name = 'student'  AND student_id IS NOT NULL AND reviewer_id IS NULL)
    OR (role_name = 'reviewer' AND reviewer_id IS NOT NULL AND student_id IS NULL)
    OR (role_name IN ('committee','finance','admin') AND student_id IS NULL AND reviewer_id IS NULL)
  )
) ENGINE = InnoDB;
