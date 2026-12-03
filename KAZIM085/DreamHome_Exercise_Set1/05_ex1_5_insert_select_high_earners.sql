-- =====================================================================
-- Exercise 1.5: Bulk Insert with INSERT ... SELECT
-- 1. Create a new table called HighEarners
-- 2. Copy every staff member earning 35000 or more into it
-- =====================================================================
USE DreamHome;

CREATE TABLE HighEarners (
    staffNo   VARCHAR(5)    NOT NULL,
    fName     VARCHAR(30)   NOT NULL,
    lName     VARCHAR(30)   NOT NULL,
    position  VARCHAR(30)   NOT NULL,
    salary    DECIMAL(9,2)  NOT NULL,
    CONSTRAINT PK_HighEarners PRIMARY KEY (staffNo)
);

-- No VALUES list: the rows come from a SELECT query
INSERT INTO HighEarners (staffNo, fName, lName, position, salary)
SELECT staffNo, fName, lName, position, salary
FROM   Staff
WHERE  salary >= 35000;

-- Expected: S001 John Smith, S003 Michael Brown, S005 David Wilson, S008 Jessica Thompson
SELECT * FROM HighEarners ORDER BY salary DESC;
