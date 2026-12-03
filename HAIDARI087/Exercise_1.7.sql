-- Method 1: INSERT OR IGNORE (skips the duplicate silently)
INSERT OR IGNORE INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
VALUES ('S001', 'John', 'Smith', 'Manager', 45000, '1980-05-15');

-- Method 2: insert only if the ID does not already exist
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S009', 'Anna', 'Clark', 'Developer', 39000, '1992-08-14'
WHERE NOT EXISTS (SELECT 1 FROM Staff WHERE StaffID = 'S009');

-- Run Method 2 again: nothing is added the second time
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S009', 'Anna', 'Clark', 'Developer', 39000, '1992-08-14'
WHERE NOT EXISTS (SELECT 1 FROM Staff WHERE StaffID = 'S009');

SELECT * FROM Staff;
