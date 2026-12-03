-- =====================================================
-- Exercise Set 1: Basic INSERT Operations
-- =====================================================

-- Clean start (so you can re-run the whole file safely)
DROP TABLE IF EXISTS PerfTest;
DROP TABLE IF EXISTS StaffWithDept;
DROP TABLE IF EXISTS Department;
DROP TABLE IF EXISTS Product;
DROP TABLE IF EXISTS HighEarners;
DROP TABLE IF EXISTS Staff;


-- -----------------------------------------------------
-- Exercise 1.1: Insert a Single Record
-- -----------------------------------------------------
CREATE TABLE Staff (
    StaffID   VARCHAR(10) PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName  VARCHAR(50) NOT NULL,
    Position  VARCHAR(50),
    Salary    DECIMAL(10,2),          -- can be NULL
    DOB       DATE
);

INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

SELECT * FROM Staff;


-- -----------------------------------------------------
-- Exercise 1.2: Insert Multiple Records (5 in ONE statement)
-- -----------------------------------------------------
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES
    ('S002', 'Sarah',  'Johnson', 'Analyst',   32000, '1992-03-10'),
    ('S003', 'Mike',   'Brown',   'Developer', 42000, '1988-11-22'),
    ('S004', 'Emily',  'Davis',   'Analyst',   29000, '1995-07-30'),
    ('S005', 'David',  'Wilson',  'Developer', 40000, '1990-01-18'),
    ('S006', 'Anna',   'Lee',     'Trainee',   20000, '2000-09-05');

SELECT * FROM Staff;


-- -----------------------------------------------------
-- Exercise 1.3: Insert with NULL Values (no salary)
-- -----------------------------------------------------
-- Option A: leave the Salary column out
INSERT INTO Staff (StaffID, FirstName, LastName, Position, DOB)
VALUES ('S007', 'Peter', 'Miller', 'Trainee', '2001-02-14');

-- Option B (same result): write NULL explicitly
-- INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
-- VALUES ('S007', 'Peter', 'Miller', 'Trainee', NULL, '2001-02-14');

SELECT * FROM Staff WHERE Salary IS NULL;


-- -----------------------------------------------------
-- Exercise 1.4: Insert with Different Column Order
-- -----------------------------------------------------
-- The values follow the order I wrote in the column list,
-- NOT the order of the table definition.
INSERT INTO Staff (LastName, StaffID, FirstName, Position, Salary, DOB)
VALUES ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000, '1991-06-20');

SELECT * FROM Staff WHERE StaffID = 'S008';


-- -----------------------------------------------------
-- Exercise 1.5: Bulk Insert with INSERT ... SELECT
-- -----------------------------------------------------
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


-- -----------------------------------------------------
-- Exercise 1.6: Insert with DEFAULT Values
-- -----------------------------------------------------
CREATE TABLE Product (
    ProductID   INT PRIMARY KEY,
    ProductName VARCHAR(100) NOT NULL,
    Price       DECIMAL(10,2) DEFAULT 0.00,
    Quantity    INT DEFAULT 0,
    Status      VARCHAR(20) DEFAULT 'Active'
);

-- Specifying ALL columns
INSERT INTO Product (ProductID, ProductName, Price, Quantity, Status)
VALUES (1, 'Laptop', 7500.00, 10, 'Active');

-- Only required columns -> Price=0.00, Quantity=0, Status='Active'
INSERT INTO Product (ProductID, ProductName)
VALUES (2, 'Mouse');

-- Some optional columns only -> Quantity and Status use defaults
INSERT INTO Product (ProductID, ProductName, Price)
VALUES (3, 'Keyboard', 250.00);

SELECT * FROM Product;


-- -----------------------------------------------------
-- Exercise 1.7: Insert and Handle Duplicate Key Prevention
-- -----------------------------------------------------
-- This would FAIL (S001 already exists -> primary key violation):
-- INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
-- VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

-- Safe way: insert ONLY IF the StaffID does not exist yet
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15'
FROM (SELECT 1 AS x) AS t
WHERE NOT EXISTS (SELECT 1 FROM Staff WHERE StaffID = 'S001');
-- 0 rows inserted, no error (S001 already there)

-- Same safe pattern with a NEW id -> this one DOES insert
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S009', 'Omar', 'Khalil', 'Developer', 41000, '1993-04-12'
FROM (SELECT 1 AS x) AS t
WHERE NOT EXISTS (SELECT 1 FROM Staff WHERE StaffID = 'S009');

SELECT * FROM Staff;

-- (MySQL shortcuts: INSERT IGNORE ...  or  INSERT ... ON DUPLICATE KEY UPDATE ...)


-- -----------------------------------------------------
-- Exercise 1.8: Multi-Table Insert (Related Records)
-- -----------------------------------------------------
CREATE TABLE Department (
    DeptID   INT PRIMARY KEY,
    DeptName VARCHAR(50) NOT NULL
);

CREATE TABLE StaffWithDept (
    StaffID   VARCHAR(10) PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName  VARCHAR(50) NOT NULL,
    DeptID    INT NOT NULL,
    FOREIGN KEY (DeptID) REFERENCES Department(DeptID)
);

-- Parent first (department), then child (staff)
INSERT INTO Department (DeptID, DeptName) VALUES (1, 'IT');
INSERT INTO Department (DeptID, DeptName) VALUES (2, 'HR');

INSERT INTO StaffWithDept (StaffID, FirstName, LastName, DeptID)
VALUES ('S001', 'John', 'Smith', 1);

-- This would FAIL: department 99 does not exist (referential integrity)
-- INSERT INTO StaffWithDept (StaffID, FirstName, LastName, DeptID)
-- VALUES ('S002', 'Sarah', 'Johnson', 99);

SELECT s.StaffID, s.FirstName, s.LastName, d.DeptName
FROM StaffWithDept s
JOIN Department d ON s.DeptID = d.DeptID;


-- -----------------------------------------------------
-- Exercise 1.9: Conditional Insert Based on Business Logic
-- -----------------------------------------------------
-- Rule: only insert if salary is between 20000 and 60000

-- Salary 45000 -> allowed -> inserted
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S010', 'Laila', 'Amrani', 'Analyst', 45000, '1994-08-25'
FROM (SELECT 1 AS x) AS t
WHERE 45000 BETWEEN 20000 AND 60000;

-- Salary 90000 -> NOT allowed -> 0 rows inserted
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S011', 'Karim', 'Benali', 'Analyst', 90000, '1989-12-01'
FROM (SELECT 1 AS x) AS t
WHERE 90000 BETWEEN 20000 AND 60000;

SELECT * FROM Staff WHERE StaffID IN ('S010', 'S011');   -- only S010 appears


-- -----------------------------------------------------
-- Exercise 1.10: Performance Comparison - Single vs Bulk Insert
-- -----------------------------------------------------
CREATE TABLE PerfTest (
    ID   INT PRIMARY KEY,
    Name VARCHAR(50)
);

-- Approach 1: three separate statements (3 round trips to the server)
INSERT INTO PerfTest (ID, Name) VALUES (1, 'Item 1');
INSERT INTO PerfTest (ID, Name) VALUES (2, 'Item 2');
INSERT INTO PerfTest (ID, Name) VALUES (3, 'Item 3');

-- Approach 2: ONE bulk statement (1 round trip)
INSERT INTO PerfTest (ID, Name)
VALUES (4, 'Item 4'), (5, 'Item 5'), (6, 'Item 6');

SELECT COUNT(*) AS total_rows FROM PerfTest;   -- 6

-- Observation: bulk insert is faster in production because there is
-- less network overhead, less parsing, and fewer log/commit operations.
-- With only 3 rows you will not see a difference; with 100,000 rows you will.
