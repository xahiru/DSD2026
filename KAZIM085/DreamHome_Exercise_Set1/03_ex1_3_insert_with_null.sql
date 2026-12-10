-- =====================================================================
-- Exercise 1.3: Insert with NULL Values
-- Insert a staff member WITHOUT a salary (salary = NULL).
-- =====================================================================
USE DreamHome;

-- Way 1: write NULL explicitly
INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
VALUES ('S007', 'Peter', 'Miller', 'Trainee', NULL, '2000-02-11');

-- Way 2: leave the column out of the list -> it gets NULL automatically
INSERT INTO Staff (staffNo, fName, lName, position, DOB)
VALUES ('S011', 'Anna', 'Clark', 'Trainee', '2001-08-25');

-- Find the rows with no salary (use IS NULL, never "= NULL")
SELECT * FROM Staff WHERE salary IS NULL;
