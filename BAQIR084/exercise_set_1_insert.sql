-- ============================================================
-- Exercise Set 1: Basic INSERT Operations
-- Course : DSD2026   |   Student: ASKARY, ID: 20243120084 
-- Written for MySQL 8.x (InnoDB)
-- ============================================================

-- Clean start so the script can be re-run
USE dsd2026;
DROP TABLE IF EXISTS StaffDepartment;
DROP TABLE IF EXISTS Department;
DROP TABLE IF EXISTS PerfTest;
DROP TABLE IF EXISTS Product;
DROP TABLE IF EXISTS HighEarners;
DROP TABLE IF EXISTS Staff;

-- ------------------------------------------------------------
-- Exercise 1.1: Insert a Single Record
-- ------------------------------------------------------------
CREATE TABLE Staff (
    StaffID   VARCHAR(10) PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName  VARCHAR(50) NOT NULL,
    Position  VARCHAR(50),
    Salary    DECIMAL(10,2),          -- nullable (needed for 1.3)
    DOB       DATE
);

INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

SELECT * FROM Staff;

-- ------------------------------------------------------------
-- Exercise 1.2: Insert Multiple Records (5 rows, one statement)
-- ------------------------------------------------------------
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES
    ('S002', 'Sarah',   'Johnson',  'Analyst',   32000, '1988-03-22'),
    ('S003', 'Michael', 'Brown',    'Developer', 42000, '1985-11-08'),
    ('S004', 'Emily',   'Davis',    'Analyst',   33000, '1990-07-14'),
    ('S005', 'David',   'Wilson',   'Developer', 40000, '1987-01-30'),
    ('S006', 'Lisa',    'Anderson', 'Trainee',   22000, '1999-09-05');

SELECT * FROM Staff;

-- ------------------------------------------------------------
-- Exercise 1.3: Insert with NULL Values (no salary)
-- ------------------------------------------------------------
-- Option A: list Salary explicitly as NULL
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S007', 'Peter', 'Miller', 'Trainee', NULL, '2000-02-10');

-- Option B (equivalent): simply omit the column -> it becomes NULL
-- INSERT INTO Staff (StaffID, FirstName, LastName, Position, DOB)
-- VALUES ('S007', 'Peter', 'Miller', 'Trainee', '2000-02-10');

SELECT * FROM Staff WHERE Salary IS NULL;      -- use IS NULL, never "= NULL"

-- ------------------------------------------------------------
-- Exercise 1.4: Insert with Different Column Order
-- Values must follow the column list you write, not the table order.
-- ------------------------------------------------------------
INSERT INTO Staff (LastName, StaffID, FirstName, Position, Salary, DOB)
VALUES ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000, '1991-06-20');

SELECT * FROM Staff WHERE StaffID = 'S008';

-- ------------------------------------------------------------
-- Exercise 1.5: Bulk Insert with INSERT ... SELECT
-- ------------------------------------------------------------
CREATE TABLE HighEarners (
    StaffID   VARCHAR(10) PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName  VARCHAR(50) NOT NULL,
    Position  VARCHAR(50),
    Salary    DECIMAL(10,2)
);

INSERT INTO HighEarners (StaffID, FirstName, LastName, Position, Salary)
SELECT StaffID, FirstName, LastName, Position, Salary
FROM   Staff
WHERE  Salary >= 35000;

SELECT * FROM HighEarners;   -- expect S001, S003, S005, S008

-- ------------------------------------------------------------
-- Exercise 1.6: Insert with DEFAULT Values
-- ------------------------------------------------------------
CREATE TABLE Product (
    ProductID   INTEGER PRIMARY KEY,
    ProductName VARCHAR(100) NOT NULL,
    Price       DECIMAL(10,2) DEFAULT 9.99,
    Stock       INTEGER       DEFAULT 0,
    Category    VARCHAR(50)   DEFAULT 'General',
    CreatedDate DATE          DEFAULT (CURRENT_DATE)   -- MySQL 8.0.13+ needs the parentheses
);

-- Only the required column: every other column uses its DEFAULT
INSERT INTO Product (ProductID, ProductName) VALUES (1, 'Notebook');

-- Some optional columns supplied, the rest default
INSERT INTO Product (ProductID, ProductName, Price) VALUES (2, 'Pen', 1.50);

-- All columns supplied
INSERT INTO Product (ProductID, ProductName, Price, Stock, Category, CreatedDate)
VALUES (3, 'Laptop', 899.00, 15, 'Electronics', '2026-11-29');

-- Explicitly request the default for a column
INSERT INTO Product (ProductID, ProductName, Price)
VALUES (4, 'Stapler', DEFAULT);

SELECT * FROM Product;

-- ------------------------------------------------------------
-- Exercise 1.7: Prevent Duplicate Inserts
-- ------------------------------------------------------------
-- Plain INSERT of an existing key would fail (PRIMARY KEY violation):
-- INSERT INTO Staff (...) VALUES ('S001', ...);   -- ERROR

-- Portable approach: insert only if the key does not already exist
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM Staff WHERE StaffID = 'S001');   -- 0 rows inserted

INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S009', 'Karen', 'White', 'Analyst', 34000, '1992-12-01'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM Staff WHERE StaffID = 'S009');   -- 1 row inserted

-- MySQL shortcut 1: INSERT IGNORE silently skips rows that violate a key
INSERT IGNORE INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');   -- skipped (warning only)

-- MySQL shortcut 2: UPSERT - insert, or update the existing row if the key exists
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S009', 'Karen', 'White', 'Analyst', 35000, '1992-12-01')
ON DUPLICATE KEY UPDATE Salary = VALUES(Salary);                   -- S009 salary becomes 35000

SELECT COUNT(*) AS total_staff FROM Staff;   -- 9 (S001 was not duplicated)

-- ------------------------------------------------------------
-- Exercise 1.8: Multi-Table Insert (Referential Integrity)
-- ------------------------------------------------------------
CREATE TABLE Department (
    DeptID   INTEGER PRIMARY KEY,
    DeptName VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE StaffDepartment (
    StaffID VARCHAR(10) NOT NULL,
    DeptID  INTEGER     NOT NULL,
    PRIMARY KEY (StaffID, DeptID),
    FOREIGN KEY (StaffID) REFERENCES Staff(StaffID),
    FOREIGN KEY (DeptID)  REFERENCES Department(DeptID)
);

-- Parent rows first, then child rows
INSERT INTO Department (DeptID, DeptName)
VALUES (1, 'Management'), (2, 'Engineering'), (3, 'Analytics');

INSERT INTO StaffDepartment (StaffID, DeptID)
VALUES ('S001', 1), ('S003', 2), ('S005', 2), ('S002', 3), ('S004', 3);

-- This would be REJECTED (department 99 does not exist):
-- INSERT INTO StaffDepartment (StaffID, DeptID) VALUES ('S006', 99);
-- (InnoDB enforces foreign keys by default.)

SELECT s.StaffID, s.FirstName, s.LastName, d.DeptName
FROM   Staff s
JOIN   StaffDepartment sd ON sd.StaffID = s.StaffID
JOIN   Department d       ON d.DeptID   = sd.DeptID;

-- ------------------------------------------------------------
-- Exercise 1.9: Conditional Insert (business rule: salary 20000-100000)
-- ------------------------------------------------------------
-- Valid salary -> inserted
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S010', 'Omar', 'Hassan', 'Developer', 41000, '1993-04-18'
FROM DUAL
WHERE  41000 BETWEEN 20000 AND 100000;

-- Salary out of range -> nothing inserted
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S011', 'Test', 'Person', 'Developer', 150000, '1990-01-01'
FROM DUAL
WHERE  150000 BETWEEN 20000 AND 100000;

SELECT StaffID, FirstName, Salary FROM Staff WHERE StaffID IN ('S010', 'S011');
-- Only S010 appears.

-- ------------------------------------------------------------
-- Exercise 1.10: Single vs Bulk Insert
-- ------------------------------------------------------------
CREATE TABLE PerfTest (ID INTEGER PRIMARY KEY, Val VARCHAR(20)) ENGINE=InnoDB;

-- Approach A: many single-row statements (one round trip + one commit each)
INSERT INTO PerfTest VALUES (1, 'a');
INSERT INTO PerfTest VALUES (2, 'b');
INSERT INTO PerfTest VALUES (3, 'c');
INSERT INTO PerfTest VALUES (4, 'd');
INSERT INTO PerfTest VALUES (5, 'e');

-- Approach B: one multi-row statement (one round trip, parsed once)
INSERT INTO PerfTest VALUES
    (6, 'f'), (7, 'g'), (8, 'h'), (9, 'i'), (10, 'j');

SELECT COUNT(*) AS rows_inserted FROM PerfTest;   -- 10

-- Observation: with 10 rows the gap is invisible. With thousands of rows,
-- bulk insert (optionally wrapped in one transaction) is far faster because
-- it avoids repeated parsing, network round trips and per-row commits.
-- To measure it in MySQL:  SET profiling = 1;  run each approach;  SHOW PROFILES;
