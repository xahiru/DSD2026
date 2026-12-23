-- Each block demonstrates a transaction's selected isolation level.
SHOW default_transaction_isolation;

BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT COUNT(*) AS visible_reservations FROM university.reservations;
COMMIT;

BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT COUNT(*) AS first_snapshot_count FROM university.reservations;
-- In a second session, insert and COMMIT a reservation before repeating this
-- SELECT. The second count in this transaction remains on the original snapshot.
SELECT COUNT(*) AS same_snapshot_count FROM university.reservations;
COMMIT;

BEGIN ISOLATION LEVEL SERIALIZABLE;
SELECT COUNT(*) AS serializable_snapshot_count FROM university.reservations;
COMMIT;

-- READ COMMITTED: each statement gets a fresh committed snapshot.
-- REPEATABLE READ: statements in one transaction keep the same snapshot.
-- SERIALIZABLE: PostgreSQL detects unsafe read/write dependencies; a
-- serialization_failure (SQLSTATE 40001) requires retrying the whole transaction.
