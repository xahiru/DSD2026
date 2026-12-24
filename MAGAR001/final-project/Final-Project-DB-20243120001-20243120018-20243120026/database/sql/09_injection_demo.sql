-- =====================================================================
-- File    : 09_injection_demo.sql
-- Purpose : SQL injection demonstration.
--   sp_find_student_safe   : PREPARE + EXECUTE USING with a bound value
--                            (SAFE). Returns only directory columns
--                            (student_id, full_name, dept_id); inputs
--                            shorter than 3 characters yield 0 rows; this
--                            is the only search procedure granted to students.
--   sp_find_student_unsafe : builds SQL by string concatenation
--                            (VULNERABLE - demo only). Runs SQL SECURITY
--                            INVOKER and is NOT granted to any application
--                            role, so only root / admin can run it to show
--                            the leak. NEVER grant it to students.
--
-- Run experiments/functional_tests.py (section C): the safe procedure
-- returns 0 rows for the payload, the student is denied EXECUTE on the
-- unsafe procedure, and root (DBA, demo only) shows the unsafe leak.
-- =====================================================================

USE scholarship_db;

DROP PROCEDURE IF EXISTS sp_find_student_unsafe;
DROP PROCEDURE IF EXISTS sp_find_student_safe;

DELIMITER $$

-- VULNERABLE (demo only): user input is pasted directly into SQL text.
-- SECURITY INVOKER means it can never read more than its caller could.
CREATE PROCEDURE sp_find_student_unsafe(IN p_name VARCHAR(80))
SQL SECURITY INVOKER
BEGIN
  SET @sql = CONCAT(
    'SELECT student_id, full_name, email, phone FROM student ',
    'WHERE full_name LIKE ''', p_name, '%''');
  PREPARE stmt FROM @sql;
  EXECUTE stmt;
  DEALLOCATE PREPARE stmt;
END$$

-- SAFE: fixed statement text, value bound with USING; no email/phone.
CREATE PROCEDURE sp_find_student_safe(IN p_name VARCHAR(80))
SQL SECURITY DEFINER
BEGIN
  SET @pattern = IF(p_name IS NULL OR CHAR_LENGTH(TRIM(p_name)) < 3,
                    NULL,
                    CONCAT(TRIM(p_name), '%'));
  PREPARE stmt FROM
    'SELECT student_id, full_name, dept_id FROM student WHERE full_name LIKE ? ORDER BY student_id';
  EXECUTE stmt USING @pattern;
  DEALLOCATE PREPARE stmt;
END$$

DELIMITER ;

-- Students may call only the safe, non-PII search procedure -----------
GRANT EXECUTE ON PROCEDURE scholarship_db.sp_find_student_safe TO role_student;
-- sp_find_student_unsafe is intentionally NOT granted to any role.
-- Only root / admin (role_admin has ALL on scholarship_db) may run it.
