-- ==========================================
-- STAFF DATABASE HOMEWORK
-- ==========================================

CREATE DATABASE IF NOT EXISTS StaffDB;
USE StaffDB;

-- ==========================================
-- Exercise Set 1: Basic INSERT Operations
-- ==========================================

-- Exercise 1.1: Insert a Single Record
CREATE TABLE Staff (
    staffID VARCHAR(10) PRIMARY KEY,
    firstName VARCHAR(50),
    lastName VARCHAR(50),
    position VARCHAR(50),
    salary DECIMAL(10,2),
    dob DATE
);

INSERT INTO Staff (staffID, firstName, lastName, position, salary, dob) 
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

-- Exercise 1.2: Insert Multiple Records
INSERT INTO Staff (staffID, firstName, lastName, position, salary, dob) VALUES 
('S002', 'Sarah', 'Johnson', 'Analyst', 30000, '1990-08-20'),
('S003', 'Peter', 'Miller', 'Trainee', 20000, '2000-01-10'),
('S004', 'Emily', 'Davis', 'Developer', 40000, '1985-11-05'),
('S005', 'David', 'Brown', 'Analyst', 32000, '1992-03-15'),
('S006', 'Linda', 'Wilson', 'Manager', 48000, '1978-07-22');

-- Exercise 1.3: Insert with NULL Values
INSERT INTO Staff (staffID, firstName, lastName, position, salary, dob) 
VALUES ('S007', 'Peter', 'Miller', 'Trainee', NULL, '1999-12-01');

-- Exercise 1.4: Insert with Different Column Order
INSERT INTO Staff (lastName, staffID, firstName, position, salary, dob) 
VALUES ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000, '1991-06-20');

-- Exercise 1.5: Bulk Insert with INSERT ... SELECT
CREATE TABLE HighEarners (
    staffID VARCHAR(10) PRIMARY KEY,
    firstName VARCHAR(50),
    lastName VARCHAR(50),
    salary DECIMAL(10,2)
);

INSERT INTO HighEarners (staffID, firstName, lastName, salary)
SELECT staffID, firstName, lastName, salary 
FROM Staff 
WHERE salary >= 35000;

-- Exercise 1.6: Insert with DEFAULT Values
CREATE TABLE Product (
    productID INT AUTO_INCREMENT PRIMARY KEY,
    productName VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) DEFAULT 10.00,
    stock INT DEFAULT 0
);

INSERT INTO Product (productName, price, stock) VALUES ('Laptop', 999.99, 50);
INSERT INTO Product (productName) VALUES ('Mouse');

-- Exercise 1.7: Insert and Handle Duplicate Key Prevention
INSERT IGNORE INTO Staff (staffID, firstName, lastName, position) 
VALUES ('S001', 'John', 'Smith', 'Manager');

-- Exercise 1.8: Multi-Table Insert (Related Records)
CREATE TABLE Department (
    deptID INT PRIMARY KEY,
    deptName VARCHAR(50)
);

ALTER TABLE Staff ADD COLUMN deptID INT;
ALTER TABLE Staff ADD CONSTRAINT fk_dept FOREIGN KEY (deptID) REFERENCES Department(deptID);

INSERT INTO Department VALUES (1, 'IT Support');
INSERT INTO Staff (staffID, firstName, lastName, position, deptID) 
VALUES ('S009', 'Alice', 'Green', 'Support Tech', 1);

-- Exercise 1.9: Conditional Insert Based on Business Logic
INSERT INTO Staff (staffID, firstName, lastName, position, salary)
SELECT 'S010', 'Mark', 'Taylor', 'Analyst', 28000
WHERE 28000 BETWEEN 20000 AND 50000;

-- Exercise 1.10: Performance Comparison
INSERT INTO Staff (staffID, firstName, lastName) VALUES ('S011', 'Test', 'User1');
INSERT INTO Staff (staffID, firstName, lastName) VALUES 
('S012', 'Test', 'User2'),
('S013', 'Test', 'User3'),
('S014', 'Test', 'User4');

-- ==========================================
-- Exercise Set 2: UPDATE Operations
-- ==========================================

-- Exercise 2.1: Update Single Column
UPDATE Staff SET salary = 50000 WHERE staffID = 'S001';

-- Exercise 2.2: Update Multiple Columns
UPDATE Staff 
SET position = 'Senior Analyst', salary = 35000 
WHERE firstName = 'Sarah' AND lastName = 'Johnson';

-- Exercise 2.3: Update with Calculation
UPDATE Staff SET salary = salary * 1.10 WHERE position = 'Analyst';

-- Exercise 2.4: Update with CASE Statement
UPDATE Staff
SET salary = CASE 
    WHEN position = 'Manager' THEN salary * 1.15
    WHEN position = 'Analyst' THEN salary * 1.10
    WHEN position = 'Developer' THEN salary * 1.08
    ELSE salary * 1.05
END;

-- Exercise 2.5: Fill NULL Values
UPDATE Staff SET salary = 25000 WHERE salary IS NULL;

-- ==========================================
-- Exercise Set 3: DELETE Operations
-- ==========================================

-- Exercise 3.1: Delete a Single Record
DELETE FROM Staff WHERE staffID = 'S007';

-- Exercise 3.2: Delete Multiple Records
DELETE FROM Staff WHERE position = 'Trainee';

-- Exercise 3.3: Delete with Complex Condition
DELETE FROM Staff WHERE position = 'Analyst' AND salary < 30000;

-- Exercise 3.4: Soft Delete (UPDATE instead of DELETE)
ALTER TABLE Staff ADD COLUMN is_active BOOLEAN DEFAULT TRUE;
UPDATE Staff SET is_active = FALSE WHERE position = 'Developer';

-- ==========================================
-- Exercise Set 4: Transactions
-- ==========================================

-- Exercise 4.1: Simple Transaction - Salary Transfer
START TRANSACTION;
UPDATE Staff SET salary = salary - 5000 WHERE staffID = 'S001';
UPDATE Staff SET salary = salary + 5000 WHERE staffID = 'S002';
COMMIT;

-- Exercise 4.2: Transaction with Rollback
START TRANSACTION;
UPDATE Staff SET salary = 99999 WHERE staffID = 'S001';
ROLLBACK;

-- Exercise 4.3: Transaction with Error Handling
START TRANSACTION;
INSERT INTO Staff (staffID, firstName, lastName) VALUES ('S015', 'Error', 'Test');
ROLLBACK;

-- ==========================================
-- Exercise Set 5: Combined Operations
-- ==========================================

-- Exercise 5.1: Real-World Scenario - Promotion
UPDATE Staff 
SET position = 'Senior Developer', salary = salary * 1.25 
WHERE firstName = 'Sarah' AND lastName = 'Johnson';

-- Exercise 5.2: Scenario - New Department
INSERT INTO Department VALUES (2, 'Support');
INSERT INTO Staff (staffID, firstName, lastName, position, deptID) VALUES 
('S016', 'Tom', 'Hardy', 'Support', 2),
('S017', 'Jerry', 'Mouse', 'Support', 2),
('S018', 'Sponge', 'Bob', 'Support', 2);

-- Exercise 5.3: Scenario - Annual Review and Raises
UPDATE Staff
SET salary = CASE 
    WHEN position = 'Manager' THEN salary * 1.10
    WHEN position = 'Analyst' THEN salary * 1.05
    ELSE salary * 1.03
END;

DELETE FROM Staff WHERE position = 'Trainee';

-- ==========================================
-- Exercise Set 6: Challenge Problems
-- ==========================================

-- Challenge 1: Salary Budget Constraint
INSERT INTO Staff (staffID, firstName, lastName, position, salary) VALUES 
('S019', 'Dev', 'One', 'Developer', 30000),
('S020', 'Dev', 'Two', 'Developer', 30000);

-- Challenge 2: Balance Skill Levels
START TRANSACTION;
SET @mgr_count = (SELECT COUNT(*) FROM Staff WHERE position = 'Manager');
DELETE FROM Staff WHERE staffID = 'S006' AND @mgr_count > 1;
COMMIT;

-- Challenge 3: Audit Trail
CREATE TABLE SalaryAudit (
    auditID INT AUTO_INCREMENT PRIMARY KEY,
    staffID VARCHAR(10),
    oldSalary DECIMAL(10,2),
    newSalary DECIMAL(10,2),
    changeDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //
CREATE TRIGGER TrackSalaryChange
BEFORE UPDATE ON Staff
FOR EACH ROW
BEGIN
    IF OLD.salary <> NEW.salary THEN
        INSERT INTO SalaryAudit (staffID, oldSalary, newSalary)
        VALUES (OLD.staffID, OLD.salary, NEW.salary);
    END IF;
END;
//
DELIMITER ;

UPDATE Staff SET salary = salary + 1000 WHERE staffID = 'S001';