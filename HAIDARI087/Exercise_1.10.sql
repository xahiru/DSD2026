DROP TABLE IF EXISTS TestSingle;
DROP TABLE IF EXISTS TestBulk;

CREATE TABLE TestSingle (ID INTEGER PRIMARY KEY, Name VARCHAR(50), Value INTEGER);
CREATE TABLE TestBulk   (ID INTEGER PRIMARY KEY, Name VARCHAR(50), Value INTEGER);

-- Approach 1: single inserts (one statement per row)
INSERT INTO TestSingle VALUES (1, 'Item1', 100);
INSERT INTO TestSingle VALUES (2, 'Item2', 200);
INSERT INTO TestSingle VALUES (3, 'Item3', 300);
INSERT INTO TestSingle VALUES (4, 'Item4', 400);
INSERT INTO TestSingle VALUES (5, 'Item5', 500);

-- Approach 2: bulk insert (one statement for all rows)
INSERT INTO TestBulk VALUES
    (1, 'Item1', 100),
    (2, 'Item2', 200),
    (3, 'Item3', 300),
    (4, 'Item4', 400),
    (5, 'Item5', 500);

SELECT 'Single' AS Method, COUNT(*) AS Rows FROM TestSingle
UNION ALL
SELECT 'Bulk', COUNT(*) FROM TestBulk;
