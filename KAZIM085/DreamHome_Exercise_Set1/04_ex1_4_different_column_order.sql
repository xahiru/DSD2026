-- =====================================================================
-- Exercise 1.4: Insert with Different Column Order
-- Jessica Thompson, S008, Supervisor, 38000, DOB 1991-06-20
-- The columns are listed in a DIFFERENT order from the table definition;
-- each value only has to match the column name in the same position.
-- =====================================================================
USE DreamHome;

INSERT INTO Staff (lName, staffNo, fName, position, salary, DOB)
VALUES ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000, '1991-06-20');

SELECT * FROM Staff WHERE staffNo = 'S008';
