-- =====================================================================
-- Exercise 1.7: Insert and Handle Duplicate Key Prevention
-- Three safe ways to insert when the row may already exist.
-- (A plain INSERT of S001 again would fail with
--  "Error 1062: Duplicate entry 'S001' for key 'staff.PRIMARY'".)
-- =====================================================================
USE DreamHome;

-- Try it yourself (remove the -- to see the error, then put it back):
-- INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
-- VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

-- Method 1: INSERT IGNORE -> duplicate row is skipped (only a warning)
INSERT IGNORE INTO Staff (staffNo, fName, lName, position, salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');
SELECT ROW_COUNT() AS rows_inserted_by_insert_ignore;     -- 0 = nothing inserted

-- Method 2: INSERT ... WHERE NOT EXISTS -> insert only if the key is new
INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
SELECT 'S009', 'Robert', 'Taylor', 'Developer', 41000, '1992-04-17'
FROM   DUAL
WHERE  NOT EXISTS (SELECT 1 FROM Staff WHERE staffNo = 'S009');
SELECT ROW_COUNT() AS rows_inserted_first_time;           -- 1 = inserted

-- Run the same statement again: now S009 exists, so nothing happens
INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
SELECT 'S009', 'Robert', 'Taylor', 'Developer', 41000, '1992-04-17'
FROM   DUAL
WHERE  NOT EXISTS (SELECT 1 FROM Staff WHERE staffNo = 'S009');
SELECT ROW_COUNT() AS rows_inserted_second_time;          -- 0 = skipped

-- Method 3: INSERT ... ON DUPLICATE KEY UPDATE ("upsert")
-- If S002 already exists, update her salary instead of failing.
INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
VALUES ('S002', 'Sarah', 'Johnson', 'Analyst', 31000, '1990-03-22') AS new
ON DUPLICATE KEY UPDATE salary = new.salary;

-- Check: still only one S001, one S009, and S002 salary is now 31000
SELECT staffNo, fName, lName, salary FROM Staff
WHERE  staffNo IN ('S001', 'S002', 'S009');
