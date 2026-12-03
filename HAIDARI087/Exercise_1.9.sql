-- Valid: salary 35000 is within the allowed range 20000-100000, so it is inserted
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S012', 'Nora', 'Hill', 'Analyst', 35000, '1994-05-05'
WHERE 35000 BETWEEN 20000 AND 100000;

-- Invalid: salary 150000 is outside the range, so nothing is inserted
INSERT INTO Staff (StaffID, FirstName, LastName, Position, Salary, DOB)
SELECT 'S013', 'Omar', 'Reed', 'Developer', 150000, '1990-09-09'
WHERE 150000 BETWEEN 20000 AND 100000;

SELECT * FROM Staff WHERE StaffID IN ('S012', 'S013');
