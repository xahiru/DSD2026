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
