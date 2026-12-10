-- =====================================================================
--  SQL Practice Exercises & Solutions  (SQLite / DB Browser for SQLite)
--  Run the file top to bottom on an EMPTY database (it is repeatable).
--  Lines starting with "-- EXPECTED ERROR" are demos that fail on purpose;
--  they are commented out so the whole script runs without stopping.
--  Transaction keywords (BEGIN/COMMIT/ROLLBACK) are shown as comments:
--  in DB Browser use  Write Changes = COMMIT,  Revert Changes = ROLLBACK.
-- =====================================================================

PRAGMA foreign_keys = ON;

DROP TRIGGER IF EXISTS protect_min_staff;
DROP TRIGGER IF EXISTS trg_salary_audit;
DROP TABLE IF EXISTS SalaryAudit;
DROP TABLE IF EXISTS PerfTest;
DROP TABLE IF EXISTS Product;
DROP TABLE IF EXISTS HighEarners;
DROP TABLE IF EXISTS Staff;
DROP TABLE IF EXISTS Department;

-- =====================================================================
-- EXERCISE SET 1: BASIC INSERT OPERATIONS
-- =====================================================================

-- Exercise 1.1: Insert a single record -------------------------------
CREATE TABLE Staff (
    StaffID   TEXT PRIMARY KEY,
    FirstName TEXT NOT NULL,
    LastName  TEXT NOT NULL,
    Position  TEXT,
    Salary    REAL,
    DOB       TEXT
);

INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

-- Exercise 1.2: Insert multiple records (5 rows, one statement) ------
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB) VALUES
('S002', 'Sarah', 'Johnson', 'Analyst',   32000, '1990-03-12'),
('S003', 'Mike',  'Brown',   'Developer', 40000, '1988-07-21'),
('S004', 'Emily', 'Davis',   'Analyst',   31000, '1992-11-02'),
('S005', 'David', 'Wilson',  'Developer', 42000, '1985-01-30'),
('S006', 'Anna',  'Taylor',  'Trainee',   20000, '1999-09-09');

-- Exercise 1.3: Insert with NULL value (no salary) -------------------
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S007', 'Peter', 'Miller', 'Trainee', NULL, '2000-04-18');

-- Exercise 1.4: Different column order -------------------------------
INSERT INTO Staff (LastName, StaffID, FirstName, Position, Salary, DOB)
VALUES ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000, '1991-06-20');

-- Exercise 1.5: Bulk insert with INSERT ... SELECT -------------------
CREATE TABLE HighEarners (
    StaffID   TEXT PRIMARY KEY,
    FirstName TEXT NOT NULL,
    LastName  TEXT NOT NULL,
    Position  TEXT,
    Salary    REAL,
    DOB       TEXT
);

INSERT INTO HighEarners
SELECT * FROM Staff WHERE Salary >= 35000;

-- Exercise 1.6: DEFAULT values ---------------------------------------
CREATE TABLE Product (
    ProductID   INTEGER PRIMARY KEY AUTOINCREMENT,
    ProductName TEXT NOT NULL,
    Category    TEXT DEFAULT 'General',
    Price       REAL DEFAULT 0.0,
    Stock       INTEGER DEFAULT 0,
    CreatedDate TEXT DEFAULT CURRENT_DATE
);

INSERT INTO Product (ProductName) VALUES ('Pen');                       -- all defaults
INSERT INTO Product (ProductName, Category, Price, Stock)
VALUES ('Laptop', 'Electronics', 800, 10);                              -- all given
INSERT INTO Product (ProductName, Price) VALUES ('Notebook', 2.5);      -- some given

-- Exercise 1.7: Prevent duplicate inserts ----------------------------
-- (a) skip silently if the key already exists
INSERT OR IGNORE INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

-- (b) insert only if it does not exist yet
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S009', 'Tom', 'Hardy', 'Developer', 39000, '1989-02-14'
WHERE NOT EXISTS (SELECT 1 FROM Staff WHERE StaffID = 'S009');

-- (c) UPSERT: update if it exists, insert if it does not
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15')
ON CONFLICT(StaffID) DO UPDATE SET Salary = excluded.Salary;

-- Exercise 1.8: Related records (foreign key) ------------------------
CREATE TABLE Department (
    DeptID   INTEGER PRIMARY KEY,
    DeptName TEXT NOT NULL
);

INSERT INTO Department VALUES (1, 'Management'), (2, 'IT'), (3, 'Support');

ALTER TABLE Staff ADD COLUMN DeptID INTEGER REFERENCES Department(DeptID);

UPDATE Staff SET DeptID = 1 WHERE Position = 'Manager';
UPDATE Staff SET DeptID = 2 WHERE Position IN ('Developer', 'Analyst');

-- EXPECTED ERROR: FOREIGN KEY constraint failed (Department 99 does not exist)
-- INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID)
-- VALUES ('S099', 'Test', 'User', 'Analyst', 30000, '1990-01-01', 99);

-- Exercise 1.9: Conditional insert (salary must be 25000 - 60000) ----
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S010', 'Lily', 'Chen', 'Analyst', 33000, '1993-08-08'
WHERE 33000 BETWEEN 25000 AND 60000;           -- inserted (1 row)

INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S011', 'Rich', 'Guy', 'Manager', 90000, '1980-01-01'
WHERE 90000 BETWEEN 25000 AND 60000;           -- NOT inserted (0 rows)

-- Exercise 1.10: Single vs bulk insert -------------------------------
CREATE TABLE PerfTest (ID INTEGER PRIMARY KEY, Name TEXT);

-- Bulk: 10,000 rows in ONE statement
WITH RECURSIVE cnt(x) AS (
    SELECT 1 UNION ALL SELECT x + 1 FROM cnt WHERE x < 10000
)
INSERT INTO PerfTest SELECT x, 'Name' || x FROM cnt;
-- Single-row approach would need one INSERT statement per row (much slower).

-- =====================================================================
-- EXERCISE SET 2: UPDATE OPERATIONS
-- =====================================================================

-- Exercise 2.1: Update single column
UPDATE Staff SET Salary = 50000
WHERE FirstName = 'John' AND LastName = 'Smith';

-- Exercise 2.2: Update multiple columns
UPDATE Staff SET Position = 'Senior Analyst', Salary = 35000
WHERE FirstName = 'Sarah' AND LastName = 'Johnson';

-- Exercise 2.3: Update with calculation (10% raise for analysts)
UPDATE Staff SET Salary = Salary * 1.10
WHERE Position = 'Analyst';

-- Exercise 2.4: Update with CASE
UPDATE Staff
SET Salary = CASE Position
    WHEN 'Manager'   THEN Salary * 1.15
    WHEN 'Analyst'   THEN Salary * 1.10
    WHEN 'Developer' THEN Salary * 1.08
    ELSE                  Salary * 1.05
END
WHERE Salary IS NOT NULL;

-- Exercise 2.5: Fill NULL values
UPDATE Staff SET Salary = 25000 WHERE Salary IS NULL;

-- =====================================================================
-- EXERCISE SET 3: DELETE OPERATIONS
-- =====================================================================

-- Exercise 3.1: Delete a single record
DELETE FROM Staff WHERE StaffID = 'S007';

-- Exercise 3.2: Delete multiple records (all trainees)
DELETE FROM Staff WHERE Position = 'Trainee';

-- Exercise 3.3: Delete with complex condition (0 rows: no such analyst)
DELETE FROM Staff WHERE Position = 'Analyst' AND Salary < 30000;

-- Exercise 3.4: Soft delete (mark developers inactive)
ALTER TABLE Staff ADD COLUMN IsActive INTEGER DEFAULT 1;
UPDATE Staff SET IsActive = 0 WHERE Position = 'Developer';

-- =====================================================================
-- EXERCISE SET 4: TRANSACTIONS
-- =====================================================================

-- Exercise 4.1: Salary transfer (5000 from John to Jessica)
-- BEGIN TRANSACTION;
UPDATE Staff SET Salary = Salary - 5000 WHERE StaffID = 'S001';
UPDATE Staff SET Salary = Salary + 5000 WHERE StaffID = 'S008';
-- COMMIT;

-- Exercise 4.2: Rollback demo
-- BEGIN TRANSACTION;
-- UPDATE Staff SET Salary = 1 WHERE StaffID = 'S010';
-- SELECT Salary FROM Staff WHERE StaffID = 'S010';   -- shows 1
-- ROLLBACK;                                          -- salary is back to normal

-- Exercise 4.3: Error handling (all-or-nothing)
-- BEGIN TRANSACTION;
-- INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
--   VALUES ('S012', 'Ali', 'Khan', 'Analyst', 30000, '1994-01-01');
-- INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
--   VALUES ('S013', 'Sara', 'Lee', 'Developer', 35000, '1995-02-02');
-- INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
--   VALUES ('S001', 'Dup', 'Key', 'Manager', 1, '2000-01-01');
--   -> EXPECTED ERROR: UNIQUE constraint failed: Staff.StaffID
-- ROLLBACK;   -- S012 and S013 are undone as well

-- =====================================================================
-- EXERCISE SET 5: COMBINED OPERATIONS
-- =====================================================================

-- Exercise 5.1: Promotion (Sarah -> Senior Developer with 25% raise)
UPDATE Staff
SET Position = 'Senior Developer', Salary = Salary * 1.25
WHERE FirstName = 'Sarah' AND LastName = 'Johnson';

-- Exercise 5.2: Add 3 new staff members to the Support department
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID) VALUES
('S011', 'Nadia', 'Rahman',  'Support Agent', 28000, '1996-03-10',
        (SELECT DeptID FROM Department WHERE DeptName = 'Support')),
('S012', 'Karim', 'Hossain', 'Support Agent', 27000, '1997-07-22',
        (SELECT DeptID FROM Department WHERE DeptName = 'Support')),
('S013', 'Lina',  'Akter',   'Support Lead',  32000, '1994-11-05',
        (SELECT DeptID FROM Department WHERE DeptName = 'Support'));

-- Exercise 5.3: Annual review: raises by position, then remove trainees
UPDATE Staff
SET Salary = CASE Position
    WHEN 'Manager'   THEN Salary * 1.15
    WHEN 'Analyst'   THEN Salary * 1.10
    WHEN 'Developer' THEN Salary * 1.08
    ELSE                  Salary * 1.05
END
WHERE Salary IS NOT NULL;

DELETE FROM Staff WHERE Position = 'Trainee';

-- =====================================================================
-- EXERCISE SET 6: CHALLENGE PROBLEMS
-- =====================================================================

-- Challenge 1: Hire 2 developers with a total budget of 60000
-- Rule: salary1 + salary2 <= 60000 (e.g. 30000 + 30000, 28000 + 32000)
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID) VALUES
('S014', 'Dev', 'One', 'Developer', 30000, '1998-01-01', 2),
('S015', 'Dev', 'Two', 'Developer', 30000, '1999-01-01', 2);

-- Budget check (must be <= 60000):
-- SELECT SUM(Salary) FROM Staff WHERE StaffID IN ('S014', 'S015');

-- Challenge 2: Keep at least 1 Manager, 2 Analysts, 2 Developers
CREATE TRIGGER protect_min_staff
BEFORE DELETE ON Staff
BEGIN
    SELECT RAISE(ABORT, 'Cannot delete: minimum staffing violated')
    WHERE (OLD.Position = 'Manager'   AND (SELECT COUNT(*) FROM Staff WHERE Position = 'Manager')   <= 1)
       OR (OLD.Position = 'Analyst'   AND (SELECT COUNT(*) FROM Staff WHERE Position = 'Analyst')   <= 2)
       OR (OLD.Position = 'Developer' AND (SELECT COUNT(*) FROM Staff WHERE Position = 'Developer') <= 2);
END;

-- EXPECTED ERROR: Cannot delete: minimum staffing violated (John is the only Manager)
-- DELETE FROM Staff WHERE StaffID = 'S001';

-- Challenge 3: Audit trail for salary changes
CREATE TABLE SalaryAudit (
    AuditID   INTEGER PRIMARY KEY AUTOINCREMENT,
    StaffID   TEXT,
    OldSalary REAL,
    NewSalary REAL,
    ChangedAt TEXT DEFAULT CURRENT_TIMESTAMP
);

CREATE TRIGGER trg_salary_audit
AFTER UPDATE OF Salary ON Staff
WHEN OLD.Salary IS NOT NEW.Salary
BEGIN
    INSERT INTO SalaryAudit (StaffID, OldSalary, NewSalary)
    VALUES (OLD.StaffID, OLD.Salary, NEW.Salary);
END;

-- Test the audit trigger
UPDATE Staff SET Salary = Salary + 1000 WHERE StaffID = 'S013';
SELECT * FROM SalaryAudit;

-- =====================================================================
-- FINAL CHECK
-- =====================================================================
SELECT * FROM Staff;
