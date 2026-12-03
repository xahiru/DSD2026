-- Part 1 (run once)
PRAGMA foreign_keys = ON;

CREATE TABLE Department (
    DeptID   INTEGER PRIMARY KEY,
    DeptName VARCHAR(50) NOT NULL,
    Location VARCHAR(50)
);

INSERT INTO Department (DeptID, DeptName, Location)
VALUES (1, 'IT', 'Building A'),
       (2, 'HR', 'Building B'),
       (3, 'Support', 'Building C');

ALTER TABLE Staff ADD COLUMN DeptID INTEGER REFERENCES Department(DeptID);

INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID)
VALUES ('S010', 'Mark', 'Evans', 'Developer', 41000, '1989-02-17', 1);

SELECT s.StaffID, s.FirstName, s.LastName, d.DeptName
FROM Staff s
JOIN Department d ON s.DeptID = d.DeptID;

-- Part 2 (run separately): fails because department 99 does not exist
PRAGMA foreign_keys = ON;

INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB, DeptID)
VALUES ('S011', 'Test', 'User', 'Developer', 30000, '1995-01-01', 99);
