-- =====================================================================
-- Exercise 1.2: Insert Multiple Records
-- Insert 5 staff members in ONE statement (one VALUES list, many rows).
-- =====================================================================
USE DreamHome;

INSERT INTO Staff (staffNo, fName, lName, position, salary, DOB)
VALUES
    ('S002', 'Sarah',   'Johnson',  'Analyst',   30000, '1990-03-22'),
    ('S003', 'Michael', 'Brown',    'Developer', 42000, '1988-11-02'),
    ('S004', 'Emily',   'Davis',    'Analyst',   28000, '1993-07-14'),
    ('S005', 'David',   'Wilson',   'Developer', 39000, '1991-01-30'),
    ('S006', 'Linda',   'Garcia',   'Assistant', 24000, '1995-09-08');

-- Five rows were added in a single statement
SELECT * FROM Staff ORDER BY staffNo;
