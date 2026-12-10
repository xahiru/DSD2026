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
