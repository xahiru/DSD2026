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
