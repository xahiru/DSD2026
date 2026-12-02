-- ============================================================
-- Exercise Set 1: Basic INSERT Operations
-- Student folder: FATIMA080 | Database: practice
-- Results are written as comments under each exercise.
-- ============================================================

CREATE DATABASE IF NOT EXISTS practice;
USE practice;

-- ------------------------------------------------------------
-- Exercise 1.1: Insert a single record
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS Staff (
    StaffID   VARCHAR(10) PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName  VARCHAR(50) NOT NULL,
    Position  VARCHAR(50),
    Salary    DECIMAL(10,2),
    DOB       DATE
);

INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

SELECT * FROM Staff;
-- RESULT: 1 row affected
-- S001 | John | Smith | Manager | 45000.00 | 1980-05-15

-- ------------------------------------------------------------
-- Exercise 1.2: Insert multiple records
-- ------------------------------------------------------------
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES
('S002', 'Sarah',   'Johnson', 'Analyst',   32000, '1990-03-12'),
('S003', 'Michael', 'Brown',   'Developer', 42000, '1988-11-02'),
('S004', 'Emily',   'Davis',   'Analyst',   30000, '1992-07-25'),
('S005', 'David',   'Wilson',  'Developer', 48000, '1985-01-30'),
('S006', 'Anna',    'Lee',     'Trainee',   22000, '1999-09-09');

SELECT * FROM Staff;
-- RESULT: 5 rows affected (Records: 5 Duplicates: 0 Warnings: 0). SELECT returns 6 rows:
-- S001 | John    | Smith    | Manager   | 45000.00 | 1980-05-15
-- S002 | Sarah   | Johnson  | Analyst   | 32000.00 | 1990-03-12
-- S003 | Michael | Brown    | Developer | 42000.00 | 1988-11-02
-- S004 | Emily   | Davis    | Analyst   | 30000.00 | 1992-07-25
-- S005 | David   | Wilson   | Developer | 48000.00 | 1985-01-30
-- S006 | Anna    | Lee      | Trainee   | 22000.00 | 1999-09-09

-- ------------------------------------------------------------
-- Exercise 1.3: Insert with NULL values
-- ------------------------------------------------------------
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S007', 'Peter', 'Miller', 'Developer', NULL, '1995-04-18');
-- RESULT: 1 row affected. Peter Miller is saved with Salary = NULL.

-- ------------------------------------------------------------
-- Exercise 1.4: Insert with different column order
-- ------------------------------------------------------------
INSERT INTO Staff (LastName, StaffID, FirstName, Position, Salary, DOB)
VALUES ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000, '1991-06-20');

SELECT * FROM Staff;
-- RESULT: 1 row affected. The values match the column list, not the table order.
-- SELECT returns 8 rows (S001 to S008), including:
-- S007 | Peter   | Miller   | Developer  | NULL     | 1995-04-18
-- S008 | Jessica | Thompson | Supervisor | 38000.00 | 1991-06-20

-- ------------------------------------------------------------
-- Exercise 1.5: Bulk insert with INSERT ... SELECT
-- ------------------------------------------------------------
CREATE TABLE HighEarners (
    StaffID   VARCHAR(10) PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName  VARCHAR(50) NOT NULL,
    Position  VARCHAR(50),
    Salary    DECIMAL(10,2),
    DOB       DATE
);

INSERT INTO HighEarners (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT StaffID, FirstName, LastName, Position, Salary, DOB
FROM Staff
WHERE Salary >= 35000;

SELECT * FROM HighEarners;
-- RESULT: 4 rows affected (Peter is not copied because NULL is never >= 35000):
-- S001 | John    | Smith    | Manager    | 45000.00 | 1980-05-15
-- S003 | Michael | Brown    | Developer  | 42000.00 | 1988-11-02
-- S005 | David   | Wilson   | Developer  | 48000.00 | 1985-01-30
-- S008 | Jessica | Thompson | Supervisor | 38000.00 | 1991-06-20

-- ------------------------------------------------------------
-- Exercise 1.6: Insert with DEFAULT values
-- ------------------------------------------------------------
CREATE TABLE Product (
    ProductID   INT AUTO_INCREMENT PRIMARY KEY,
    ProductName VARCHAR(100) NOT NULL,
    Category    VARCHAR(50)   DEFAULT 'General',
    Price       DECIMAL(10,2) DEFAULT 0.00,
    Stock       INT           DEFAULT 0,
    CreatedAt   TIMESTAMP     DEFAULT CURRENT_TIMESTAMP
);

-- With all optional columns specified
INSERT INTO Product (ProductName, Category, Price, Stock)
VALUES ('Laptop', 'Electronics', 1200.00, 10);

-- Without optional columns (defaults are used)
INSERT INTO Product (ProductName)
VALUES ('Notebook');

-- With only some optional columns
INSERT INTO Product (ProductName, Price)
VALUES ('Pen', 1.50);

SELECT * FROM Product;
-- RESULT: each INSERT affects 1 row. SELECT returns 3 rows:
-- 1 | Laptop   | Electronics | 1200.00 | 10 | (time of insert)
-- 2 | Notebook | General     | 0.00    | 0  | (time of insert)
-- 3 | Pen      | General     | 1.50    | 0  | (time of insert)

-- ------------------------------------------------------------
-- Exercise 1.7: Insert and handle duplicate key prevention
-- ------------------------------------------------------------
-- Method 1: INSERT IGNORE (skips the duplicate, no error)
INSERT IGNORE INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');
-- RESULT: 0 rows affected (duplicate skipped, 1 warning, no error)

-- Method 2: ON DUPLICATE KEY UPDATE (updates the existing row instead)
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15')
ON DUPLICATE KEY UPDATE Position = 'Manager';
-- RESULT: 0 rows affected (S001 exists and the value did not change)

-- Method 3: WHERE NOT EXISTS (inserts only if the ID is not there yet)
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S009', 'Omar', 'Khan', 'Developer', 40000, '1993-02-14'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM Staff WHERE StaffID = 'S009');
-- RESULT: 1 row affected (running it again adds nothing)

SELECT * FROM Staff;
-- RESULT: 9 rows (S001 to S009). S009 = Omar Khan, Developer, 40000.00, 1993-02-14

-- ------------------------------------------------------------
-- Exercise 1.8: Multi-table insert (related records)
-- ------------------------------------------------------------
CREATE TABLE Department (
    DeptID   INT AUTO_INCREMENT PRIMARY KEY,
    DeptName VARCHAR(50) NOT NULL UNIQUE
);

INSERT INTO Department (DeptName)
VALUES ('IT'), ('HR'), ('Finance'), ('Support');

-- Link Staff to Department with a foreign key
ALTER TABLE Staff ADD COLUMN DeptID INT;
ALTER TABLE Staff
ADD CONSTRAINT fk_staff_dept FOREIGN KEY (DeptID) REFERENCES Department(DeptID);

-- Insert a staff member into an existing department (DeptID 1 = IT)
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID)
VALUES ('S010', 'Laura', 'Garcia', 'Analyst', 34000, '1994-08-08', 1);

SELECT * FROM Department;
-- RESULT: 4 rows: 1 IT | 2 HR | 3 Finance | 4 Support

SELECT * FROM Staff;
-- RESULT: 10 rows. S010 = Laura Garcia, Analyst, 34000.00, 1994-08-08, DeptID 1.
-- All other staff have DeptID = NULL.

-- Test: department 99 does not exist
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID)
VALUES ('S099', 'Test', 'User', 'Analyst', 30000, '1990-01-01', 99);
-- RESULT: Error Code 1452. Cannot add or update a child row: a foreign key constraint fails.

-- ------------------------------------------------------------
-- Exercise 1.9: Conditional insert based on business logic
-- Rule: only insert if the salary is between 20000 and 100000
-- ------------------------------------------------------------
-- Valid salary (45000): inserted
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID)
SELECT 'S011', 'Ali', 'Rahman', 'Developer', 45000, '1996-01-10', 1
FROM DUAL
WHERE 45000 BETWEEN 20000 AND 100000;
-- RESULT: 1 row affected

-- Invalid salary (150000): rejected
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID)
SELECT 'S012', 'Zara', 'Ahmed', 'Developer', 150000, '1997-02-20', 1
FROM DUAL
WHERE 150000 BETWEEN 20000 AND 100000;
-- RESULT: 0 rows affected (rejected by the rule)

SELECT * FROM Staff;
-- RESULT: 11 rows. S011 = Ali Rahman, Developer, 45000.00, 1996-01-10, DeptID 1.
-- Zara (S012) is not in the table.

-- ------------------------------------------------------------
-- Exercise 1.10: Performance comparison - single vs bulk insert
-- ------------------------------------------------------------
CREATE TABLE PerfTest (
    ID   INT AUTO_INCREMENT PRIMARY KEY,
    Name VARCHAR(50)
);

-- Approach 1: single inserts (5 separate statements)
INSERT INTO PerfTest (Name) VALUES ('Single 1');
INSERT INTO PerfTest (Name) VALUES ('Single 2');
INSERT INTO PerfTest (Name) VALUES ('Single 3');
INSERT INTO PerfTest (Name) VALUES ('Single 4');
INSERT INTO PerfTest (Name) VALUES ('Single 5');

-- Approach 2: one bulk insert (5 rows in 1 statement)
INSERT INTO PerfTest (Name)
VALUES ('Bulk 1'), ('Bulk 2'), ('Bulk 3'), ('Bulk 4'), ('Bulk 5');

SELECT * FROM PerfTest;
-- RESULT: 10 rows: IDs 1-5 = Single 1-5, IDs 6-10 = Bulk 1-5.
-- Approach 1 needed 5 statements; approach 2 needed 1. Bulk insert is faster
-- on large data because each single insert has its own overhead.
