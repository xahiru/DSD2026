
-- Exercise 1.1
CREATE TABLE Staff (
    StaffID VARCHAR(10) PRIMARY KEY,
    FirstName VARCHAR(50),
    LastName VARCHAR(50),
    Position VARCHAR(50),
    Salary DECIMAL(10,2),
    DOB DATE
);

INSERT INTO Staff
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

SELECT * FROM Staff;


-- Exercise 1.2
INSERT INTO Staff
VALUES
('S002', 'Sarah', 'Johnson', 'Analyst', 32000, '1985-03-12'),
('S003', 'Michael', 'Brown', 'Developer', 40000, '1990-07-22'),
('S004', 'Emily', 'Davis', 'Trainee', 22000, '1998-11-08'),
('S005', 'David', 'Wilson', 'Analyst', 29000, '1988-01-17'),
('S007', 'Peter', 'Miller', 'Trainee', 24000, '1995-09-30');

SELECT * FROM Staff;


-- Exercise 1.3
INSERT INTO Staff
VALUES ('S006', 'Robert', 'Taylor', 'Developer', NULL, '1992-04-10');

SELECT * FROM Staff
WHERE StaffID = 'S006';


-- Exercise 1.4
INSERT INTO Staff (LastName, StaffID, FirstName, Position, Salary, DOB)
VALUES ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000, '1991-06-20');

SELECT * FROM Staff
WHERE StaffID = 'S008';


-- Exercise 1.5
CREATE TABLE HighEarners LIKE Staff;

INSERT INTO HighEarners
SELECT *
FROM Staff
WHERE Salary >= 35000;

SELECT * FROM HighEarners;


-- Exercise 1.6
CREATE TABLE Product (
    ProductID INT PRIMARY KEY,
    ProductName VARCHAR(100) NOT NULL,
    Price DECIMAL(10,2) DEFAULT 0,
    Stock INT DEFAULT 0
);

INSERT INTO Product
VALUES (1, 'Laptop', 1200, 10);

INSERT INTO Product (ProductID, ProductName)
VALUES (2, 'Mouse');

INSERT INTO Product (ProductID, ProductName, Price)
VALUES (3, 'Keyboard', 45);

SELECT * FROM Product;


-- Exercise 1.7
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S009', 'Daniel', 'Green', 'Developer', 42000, '1993-02-14'
WHERE NOT EXISTS (
    SELECT 1
    FROM Staff
    WHERE StaffID = 'S009'
);

SELECT * FROM Staff
WHERE StaffID = 'S009';


-- Exercise 1.8
CREATE TABLE Department (
    DepartmentID INT PRIMARY KEY,
    DepartmentName VARCHAR(50) NOT NULL
);

INSERT INTO Department
VALUES
(1, 'IT'),
(2, 'Human Resources'),
(3, 'Finance');

ALTER TABLE Staff
ADD DepartmentID INT;

ALTER TABLE Staff
ADD CONSTRAINT fk_staff_department
FOREIGN KEY (DepartmentID)
REFERENCES Department(DepartmentID);

INSERT INTO Staff
(StaffID, FirstName, LastName, Position, Salary, DOB, DepartmentID)
VALUES
('S010', 'Anna', 'White', 'Analyst', 33000, '1994-08-19', 1);

SELECT * FROM Department;

SELECT * FROM Staff
WHERE StaffID = 'S010';


-- Exercise 1.9
INSERT INTO Staff
(StaffID, FirstName, LastName, Position, Salary, DOB, DepartmentID)
SELECT 'S011', 'James', 'Lee', 'Developer', 45000, '1992-12-05', 1
WHERE 45000 BETWEEN 20000 AND 60000;

SELECT * FROM Staff
WHERE StaffID = 'S011';


-- Exercise 1.10
CREATE TABLE SingleInsertTest LIKE Staff;

CREATE TABLE BulkInsertTest LIKE Staff;

INSERT INTO SingleInsertTest
VALUES ('T001', 'Tom', 'Hill', 'Analyst', 30000, '1990-01-10', 1);

INSERT INTO SingleInsertTest
VALUES ('T002', 'Lisa', 'King', 'Developer', 40000, '1991-02-11', 1);

INSERT INTO SingleInsertTest
VALUES ('T003', 'Mark', 'Young', 'Manager', 50000, '1985-03-12', 2);

INSERT INTO BulkInsertTest
VALUES
('T001', 'Tom', 'Hill', 'Analyst', 30000, '1990-01-10', 1),
('T002', 'Lisa', 'King', 'Developer', 40000, '1991-02-11', 1),
('T003', 'Mark', 'Young', 'Manager', 50000, '1985-03-12', 2);

SELECT * FROM SingleInsertTest;

SELECT * FROM BulkInsertTest;
