
-- =====================================================================
-- DreamHome - Exercise Set 1 (Basic INSERT Operations)
-- Student : HONARJO Mohammad Kazim   ID: 20243120085   Folder: KAZIM085
-- File 00 : Create the DreamHome database
-- DBMS    : MySQL 8.0 or newer (MySQL Workbench)
-- =====================================================================

DROP DATABASE IF EXISTS DreamHome;

CREATE DATABASE DreamHome
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
  
USE DreamHome;

SHOW DATABASES;

-- >>>>>>>>>>>>>>>>>>>> 01_ex1_1_insert_single_record.sql
-- =====================================================================
-- Exercise 1.1: Insert a Single Record
-- Create a Staff table and insert one staff member:
-- John Smith, Staff ID S001, Manager, Salary 45000, DOB 1980-05-15
-- =====================================================================
USE DreamHome;

CREATE TABLE Staff (
    staffNo   VARCHAR(5)    NOT NULL,        -- e.g. S001
    fName     VARCHAR(30)   NOT NULL,
    lName     VARCHAR(30)   NOT NULL,
    position  VARCHAR(30)   NOT NULL,
    salary    DECIMAL(9,2)  NULL,            -- NULL allowed (see Exercise 1.3)
    DOB       DATE          NULL,
    CONSTRAINT PK_Staff PRIMARY KEY (staffNo)
);

INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

-- Check the result
SELECT * FROM Staff;

-- >>>>>>>>>>>>>>>>>>>> 02_ex1_2_insert_multiple_records.sql
-- =====================================================================
-- Exercise 1.2: Insert Multiple Records
-- Insert 5 staff members in ONE statement (one VALUES list, many rows).
-- =====================================================================
USE DreamHome;

INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
VALUES
    ('S002', 'Sarah',   'Johnson',  'Analyst',   30000, '1990-03-22'),
    ('S003', 'Michael', 'Brown',    'Developer', 42000, '1988-11-02'),
    ('S004', 'Emily',   'Davis',    'Analyst',   28000, '1993-07-14'),
    ('S005', 'David',   'Wilson',   'Developer', 39000, '1991-01-30'),
    ('S006', 'Linda',   'Garcia',   'Assistant', 24000, '1995-09-08');

-- Five rows were added in a single statement
SELECT * FROM Staff ORDER BY staffNo;

-- >>>>>>>>>>>>>>>>>>>> 03_ex1_3_insert_with_null.sql
-- =====================================================================
-- Exercise 1.3: Insert with NULL Values
-- Insert a staff member WITHOUT a salary (salary = NULL).
-- =====================================================================
USE DreamHome;

-- Way 1: write NULL explicitly
INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
VALUES ('S007', 'Peter', 'Miller', 'Trainee', NULL, '2000-02-11');

-- Way 2: leave the column out of the list -> it gets NULL automatically
INSERT INTO Staff (staffNo, fName, lName, position, DOB)
VALUES ('S011', 'Anna', 'Clark', 'Trainee', '2001-08-25');

-- Find the rows with no salary (use IS NULL, never "= NULL")
SELECT * FROM Staff WHERE salary IS NULL;

-- >>>>>>>>>>>>>>>>>>>> 04_ex1_4_different_column_order.sql
-- =====================================================================
-- Exercise 1.4: Insert with Different Column Order
-- Jessica Thompson, S008, Supervisor, 38000, DOB 1991-06-20
-- The columns are listed in a DIFFERENT order from the table definition;
-- each value only has to match the column name in the same position.
-- =====================================================================
USE DreamHome;

INSERT INTO Staff (lName, staffNo, fName, position, salary, DOB)
VALUES ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000, '1991-06-20');

SELECT * FROM Staff WHERE staffNo = 'S008';

-- >>>>>>>>>>>>>>>>>>>> 05_ex1_5_insert_select_high_earners.sql
-- =====================================================================
-- Exercise 1.5: Bulk Insert with INSERT ... SELECT
-- 1. Create a new table called HighEarners
-- 2. Copy every staff member earning 35000 or more into it
-- =====================================================================
USE DreamHome;

CREATE TABLE HighEarners (
    staffNo   VARCHAR(5)    NOT NULL,
    fName     VARCHAR(30)   NOT NULL,
    lName     VARCHAR(30)   NOT NULL,
    position  VARCHAR(30)   NOT NULL,
    salary    DECIMAL(9,2)  NOT NULL,
    CONSTRAINT PK_HighEarners PRIMARY KEY (staffNo)
);

-- No VALUES list: the rows come from a SELECT query
INSERT INTO HighEarners (staffNo, fName, lName, position, salary)
SELECT staffNo, fName, lName, position, salary
FROM   Staff
WHERE  salary >= 35000;

-- Expected: S001 John Smith, S003 Michael Brown, S005 David Wilson, S008 Jessica Thompson
SELECT * FROM HighEarners ORDER BY salary DESC;

-- >>>>>>>>>>>>>>>>>>>> 06_ex1_6_default_values.sql
-- =====================================================================
-- Exercise 1.6: Insert with DEFAULT Values
-- 1. Create a Product table with default values
-- 2. Insert products with AND without the optional columns
-- =====================================================================
USE DreamHome;

CREATE TABLE Product (
    productID    INT           NOT NULL AUTO_INCREMENT,
    productName  VARCHAR(50)   NOT NULL,
    category     VARCHAR(30)   NOT NULL DEFAULT 'General',
    price        DECIMAL(8,2)  NOT NULL DEFAULT 0.00,
    stockQty     INT           NOT NULL DEFAULT 0,
    isAvailable  BOOLEAN       NOT NULL DEFAULT TRUE,
    createdAt    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Product PRIMARY KEY (productID)
);

-- a) All columns given (no defaults used except productID and createdAt)
INSERT INTO Product (productName, category, price, stockQty, isAvailable)
VALUES ('Office Desk', 'Furniture', 250.00, 10, TRUE);

-- b) Only the required column -> category, price, stockQty, isAvailable,
--    createdAt and productID all take their DEFAULT values
INSERT INTO Product (productName)
VALUES ('Desk Lamp');

-- c) Some columns given, the rest use defaults
INSERT INTO Product (productName, price)
VALUES ('Whiteboard', 75.50);

-- d) Using the DEFAULT keyword on purpose
INSERT INTO Product (productName, category, price, stockQty)
VALUES ('Filing Cabinet', DEFAULT, 120.00, DEFAULT);

SELECT * FROM Product;

-- >>>>>>>>>>>>>>>>>>>> 07_ex1_7_duplicate_key_prevention.sql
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

-- >>>>>>>>>>>>>>>>>>>> 08_ex1_8_multi_table_insert.sql
-- =====================================================================
-- Exercise 1.8: Multi-Table Insert (Related Records)
-- Create a Department table and link Staff to it with a FOREIGN KEY,
-- then insert related records in the correct order (parent first).
-- =====================================================================
USE DreamHome;

-- Parent table
CREATE TABLE Department (
    deptNo    VARCHAR(4)   NOT NULL,     -- e.g. D01
    deptName  VARCHAR(40)  NOT NULL,
    location  VARCHAR(40)  NULL,
    CONSTRAINT PK_Department PRIMARY KEY (deptNo),
    CONSTRAINT UQ_DeptName   UNIQUE (deptName)
);

-- Child table: add a deptNo column to Staff that must point to a real department
ALTER TABLE Staff
    ADD COLUMN deptNo VARCHAR(4) NULL,
    ADD CONSTRAINT FK_Staff_Department
        FOREIGN KEY (deptNo) REFERENCES Department (deptNo)
        ON UPDATE CASCADE
        ON DELETE SET NULL;

-- Step 1: insert the departments (parent rows) FIRST
INSERT INTO Department (deptNo, deptName, location)
VALUES ('D01', 'Management',  'Glasgow'),
       ('D02', 'Analytics',   'London'),
       ('D03', 'Development', 'Aberdeen'),
       ('D04', 'Sales',       'Bristol');

-- Step 2: link existing staff to their departments
-- (Workbench "safe update" mode blocks UPDATEs that do not use the key column,
--  so switch it off for these three statements and back on afterwards)
SET SQL_SAFE_UPDATES = 0;
UPDATE Staff SET deptNo = 'D01' WHERE position IN ('Manager', 'Supervisor');
UPDATE Staff SET deptNo = 'D02' WHERE position = 'Analyst';
UPDATE Staff SET deptNo = 'D03' WHERE position = 'Developer';
SET SQL_SAFE_UPDATES = 1;

-- Step 3: insert a new staff member together with a NEW department,
-- inside one transaction so both rows are saved together or not at all
START TRANSACTION;
    INSERT INTO Department (deptNo, deptName, location)
    VALUES ('D05', 'Marketing', 'Edinburgh');

    INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB, deptNo)
    VALUES ('S010', 'Olivia', 'Martin', 'Assistant', 26000, '1996-12-03', 'D05');
COMMIT;

-- Referential integrity in action (remove the -- to try, then put it back):
-- D99 does not exist, so MySQL refuses the row with
-- "Error 1452: Cannot add or update a child row: a foreign key constraint fails"
-- INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB, deptNo)
-- VALUES ('S099', 'Test', 'User', 'Analyst', 30000, '1999-01-01', 'D99');

-- Show staff with their department (JOIN across the two related tables)
SELECT s.staffNo, s.fName, s.lName, s.position, d.deptNo, d.deptName
FROM   Staff s
LEFT JOIN Department d ON s.deptNo = d.deptNo
ORDER BY s.staffNo;

-- >>>>>>>>>>>>>>>>>>>> 09_ex1_9_conditional_insert.sql
-- =====================================================================
-- Exercise 1.9: Conditional Insert Based on Business Logic
-- Insert new staff ONLY if business rules are met:
--   Rule 1: salary must be between 20000 and 60000
--   Rule 2: the department must exist
--   Rule 3: a department may have at most 5 staff
--   Rule 4: the staff number must not already exist
-- =====================================================================
USE DreamHome;

-- a) Passes every rule -> 1 row inserted
INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB, deptNo)
SELECT 'S012', 'Kevin', 'Lee', 'Developer', 40000, '1994-05-19', 'D03'
FROM   DUAL
WHERE  40000 BETWEEN 20000 AND 60000                                     -- Rule 1
  AND  EXISTS (SELECT 1 FROM Department WHERE deptNo = 'D03')            -- Rule 2
  AND  (SELECT COUNT(*) FROM Staff WHERE deptNo = 'D03') < 5              -- Rule 3
  AND  NOT EXISTS (SELECT 1 FROM Staff WHERE staffNo = 'S012');          -- Rule 4
SELECT ROW_COUNT() AS kevin_inserted;      -- 1

-- b) Salary 95000 breaks Rule 1 -> 0 rows inserted (no error, just skipped)
INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB, deptNo)
SELECT 'S013', 'Mark', 'Evans', 'Developer', 95000, '1985-10-10', 'D03'
FROM   DUAL
WHERE  95000 BETWEEN 20000 AND 60000
  AND  EXISTS (SELECT 1 FROM Department WHERE deptNo = 'D03')
  AND  (SELECT COUNT(*) FROM Staff WHERE deptNo = 'D03') < 5
  AND  NOT EXISTS (SELECT 1 FROM Staff WHERE staffNo = 'S013');
SELECT ROW_COUNT() AS mark_inserted;       -- 0

-- c) Department D99 does not exist (Rule 2) -> 0 rows inserted
INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB, deptNo)
SELECT 'S014', 'Grace', 'Hall', 'Analyst', 29000, '1997-03-03', 'D99'
FROM   DUAL
WHERE  29000 BETWEEN 20000 AND 60000
  AND  EXISTS (SELECT 1 FROM Department WHERE deptNo = 'D99')
  AND  (SELECT COUNT(*) FROM Staff WHERE deptNo = 'D99') < 5
  AND  NOT EXISTS (SELECT 1 FROM Staff WHERE staffNo = 'S014');
SELECT ROW_COUNT() AS grace_inserted;      -- 0

-- d) Copy only qualifying people from a list of applicants
CREATE TABLE Applicant (
    staffNo   VARCHAR(5)    NOT NULL PRIMARY KEY,
    fName     VARCHAR(30)   NOT NULL,
    lName     VARCHAR(30)   NOT NULL,
    position  VARCHAR(30)   NOT NULL,
    salary    DECIMAL(9,2)  NOT NULL,
    DOB       DATE          NULL
);
INSERT INTO Applicant VALUES
    ('S015', 'Henry', 'King',  'Analyst',  27000, '1998-06-06'),   -- OK
    ('S016', 'Mia',   'Scott', 'Analyst',  15000, '1999-09-09'),   -- salary too low
    ('S017', 'Jack',  'Young', 'Manager',  80000, '1979-01-01');   -- salary too high

INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB, deptNo)
SELECT a.staffNo, a.fName, a.lName, a.position, a.salary, a.DOB, 'D02'
FROM   Applicant a
WHERE  a.salary BETWEEN 20000 AND 60000
  AND  a.staffNo NOT IN (SELECT staffNo FROM Staff);
SELECT ROW_COUNT() AS applicants_hired;    -- 1 (only Henry King)

SELECT * FROM Staff ORDER BY staffNo;

-- >>>>>>>>>>>>>>>>>>>> 10_ex1_10_performance_single_vs_bulk.sql
-- =====================================================================
-- Exercise 1.10: Performance Comparison - Single vs Bulk Insert
-- Insert the same 2000 rows three ways and compare the time:
--   A) 2000 single-row INSERTs, each one committed on its own
--   B) 2000 single-row INSERTs inside ONE transaction
--   C) ONE bulk INSERT ... SELECT that adds all 2000 rows at once
-- (Workbench also shows each statement's time in the Output panel.)
-- =====================================================================
USE DreamHome;

DROP TABLE IF EXISTS PerfTest;
CREATE TABLE PerfTest (
    id        INT           NOT NULL AUTO_INCREMENT PRIMARY KEY,
    method    VARCHAR(10)   NOT NULL,
    staffName VARCHAR(30)   NOT NULL,
    salary    DECIMAL(9,2)  NOT NULL
);

DROP TABLE IF EXISTS PerfResult;
CREATE TABLE PerfResult (
    method      VARCHAR(60)  NOT NULL,
    rowsAdded   INT          NOT NULL,
    timeMs      DECIMAL(10,1) NOT NULL
);

-- Procedure that inserts N rows ONE AT A TIME
DROP PROCEDURE IF EXISTS InsertOneByOne;
DELIMITER $$
CREATE PROCEDURE InsertOneByOne(IN n INT, IN m VARCHAR(10))
BEGIN
    DECLARE i INT DEFAULT 1;
    WHILE i <= n DO
        INSERT INTO PerfTest (method, staffName, salary)
        VALUES (m, CONCAT('Staff_', i), 20000 + (i MOD 30000));
        SET i = i + 1;
    END WHILE;
END $$
DELIMITER ;

SET autocommit = 1;

-- A) single inserts, each one is its own transaction (slowest)
SET @t0 = NOW(6);
CALL InsertOneByOne(2000, 'single');
INSERT INTO PerfResult
VALUES ('A) 2000 single INSERTs (autocommit each)', 2000,
        TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000);

-- B) single inserts, but committed once at the end
SET @t0 = NOW(6);
START TRANSACTION;
CALL InsertOneByOne(2000, 'single_tx');
COMMIT;
INSERT INTO PerfResult
VALUES ('B) 2000 single INSERTs in one transaction', 2000,
        TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000);

-- C) one bulk statement (fastest)
SET SESSION cte_max_recursion_depth = 5000;
SET @t0 = NOW(6);
INSERT INTO PerfTest (method, staffName, salary)
WITH RECURSIVE seq (i) AS (
    SELECT 1
    UNION ALL
    SELECT i + 1 FROM seq WHERE i < 2000
)
SELECT 'bulk', CONCAT('Staff_', i), 20000 + (i MOD 30000) FROM seq;
INSERT INTO PerfResult
VALUES ('C) 1 bulk INSERT ... SELECT (2000 rows)', 2000,
        TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000);

-- Small hand-written example of the two styles:
-- single:  INSERT INTO T VALUES (1); INSERT INTO T VALUES (2); INSERT INTO T VALUES (3);
-- bulk:    INSERT INTO T VALUES (1), (2), (3);

-- Result table: compare the times
SELECT method, rowsAdded, timeMs,
       ROUND(timeMs / (SELECT MIN(timeMs) FROM PerfResult), 1) AS times_slower_than_fastest
FROM   PerfResult;

SELECT method, COUNT(*) AS row_count FROM PerfTest GROUP BY method;

-- Why bulk is faster: one statement is parsed once, sent over the network
-- once, and written to the log/disk once, instead of 2000 times.
