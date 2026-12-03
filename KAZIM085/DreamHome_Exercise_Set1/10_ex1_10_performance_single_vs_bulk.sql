-- =====================================================================
-- Exercise 1.10: Performance Comparison - Single vs Bulk Insert
-- Insert the same 2000 rows three ways and compare the time:
--   A) 2000 single-row INSERTs, each one committed on its own
--   B) 2000 single-row INSERTs inside ONE transaction
--   C) ONE bulk INSERT ... SELECT that adds all 2000 rows at once
-- (Workbench also shows each statement's time in the Output panel.)
-- =====================================================================
USE DreamHome;

DROP TABLE IF EXISTS PerfTest;
CREATE TABLE PerfTest (
    id        INT           NOT NULL AUTO_INCREMENT PRIMARY KEY,
    method    VARCHAR(10)   NOT NULL,
    staffName VARCHAR(30)   NOT NULL,
    salary    DECIMAL(9,2)  NOT NULL
);

DROP TABLE IF EXISTS PerfResult;
CREATE TABLE PerfResult (
    method      VARCHAR(60)  NOT NULL,
    rowsAdded   INT          NOT NULL,
    timeMs      DECIMAL(10,1) NOT NULL
);

-- Procedure that inserts N rows ONE AT A TIME
DROP PROCEDURE IF EXISTS InsertOneByOne;
DELIMITER $$
CREATE PROCEDURE InsertOneByOne(IN n INT, IN m VARCHAR(10))
BEGIN
    DECLARE i INT DEFAULT 1;
    WHILE i <= n DO
        INSERT INTO PerfTest (method, staffName, salary)
        VALUES (m, CONCAT('Staff_', i), 20000 + (i MOD 30000));
        SET i = i + 1;
    END WHILE;
END $$
DELIMITER ;

SET autocommit = 1;

-- A) single inserts, each one is its own transaction (slowest)
SET @t0 = NOW(6);
CALL InsertOneByOne(2000, 'single');
INSERT INTO PerfResult
VALUES ('A) 2000 single INSERTs (autocommit each)', 2000,
        TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000);

-- B) single inserts, but committed once at the end
SET @t0 = NOW(6);
START TRANSACTION;
CALL InsertOneByOne(2000, 'single_tx');
COMMIT;
INSERT INTO PerfResult
VALUES ('B) 2000 single INSERTs in one transaction', 2000,
        TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000);

-- C) one bulk statement (fastest)
SET SESSION cte_max_recursion_depth = 5000;
SET @t0 = NOW(6);
INSERT INTO PerfTest (method, staffName, salary)
WITH RECURSIVE seq (i) AS (
    SELECT 1
    UNION ALL
    SELECT i + 1 FROM seq WHERE i < 2000
)
SELECT 'bulk', CONCAT('Staff_', i), 20000 + (i MOD 30000) FROM seq;
INSERT INTO PerfResult
VALUES ('C) 1 bulk INSERT ... SELECT (2000 rows)', 2000,
        TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000);

-- Small hand-written example of the two styles:
-- single:  INSERT INTO T VALUES (1); INSERT INTO T VALUES (2); INSERT INTO T VALUES (3);
-- bulk:    INSERT INTO T VALUES (1), (2), (3);

-- Result table: compare the times
SELECT method, rowsAdded, timeMs,
       ROUND(timeMs / (SELECT MIN(timeMs) FROM PerfResult), 1) AS times_slower_than_fastest
FROM   PerfResult;

SELECT method, COUNT(*) AS row_count FROM PerfTest GROUP BY method;

-- Why bulk is faster: one statement is parsed once, sent over the network
-- once, and written to the log/disk once, instead of 2000 times.
