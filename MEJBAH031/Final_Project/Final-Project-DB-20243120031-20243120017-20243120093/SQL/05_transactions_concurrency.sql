-- ============================================================
-- Hotel Booking and Room Management System
-- File 05: Transactions, isolation levels and recovery
-- ============================================================
-- Part A is a normal single-session script and can be run as a whole.
-- Part B needs two MySQL sessions open at the same time.
-- ============================================================

USE hotel_booking_db;

-- ------------------------------------------------------------
-- PART A. ACID and transaction control examples (single session)
-- ------------------------------------------------------------

-- A1. Show the default isolation level (MySQL default: REPEATABLE READ)
SELECT @@transaction_isolation AS default_isolation;

-- A2. Change isolation level for the current session
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT @@transaction_isolation AS current_isolation;
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;

-- A3. ROLLBACK example: create a booking, then cancel the transaction
START TRANSACTION;

INSERT INTO booking
    (guest_id, room_id, staff_id, check_in_date, check_out_date,
     status, total_amount)
VALUES
    (1, 1, 3, '2026-12-20', '2026-12-22', 'Booked', 440.00);

SELECT booking_id, guest_id, room_id, status, total_amount
FROM booking
WHERE guest_id = 1 AND check_in_date = '2026-12-20';

ROLLBACK;

-- The row must not exist after ROLLBACK
SELECT COUNT(*) AS rows_after_rollback
FROM booking
WHERE guest_id = 1 AND check_in_date = '2026-12-20';

-- A4. SAVEPOINT example: keep the booking, drop the payment
START TRANSACTION;

INSERT INTO booking
    (guest_id, room_id, staff_id, check_in_date, check_out_date,
     status, total_amount)
VALUES
    (1, 1, 3, '2026-12-24', '2026-12-26', 'Booked', 440.00);
SET @new_booking = LAST_INSERT_ID();

SAVEPOINT after_booking;

INSERT INTO payment (booking_id, amount, method, payment_status)
VALUES (@new_booking, 440.00, 'Card', 'Pending');

ROLLBACK TO SAVEPOINT after_booking;

COMMIT;

-- Booking exists, payment was rolled back
SELECT booking_id, status, total_amount
FROM booking WHERE booking_id = @new_booking;

SELECT COUNT(*) AS payment_rows
FROM payment WHERE booking_id = @new_booking;

-- Clean the test booking so the demo data stays unchanged
DELETE FROM booking WHERE booking_id = @new_booking;

-- A5. Procedure test: make a booking, check in, check out
CALL sp_make_booking(2, 3, 3, '2026-12-27', '2026-12-29', 'Card',
                     @bid, @msg);
SELECT @bid AS new_booking_id, @msg AS message;

CALL sp_check_in(@bid, @msg);
SELECT @msg AS message;

CALL sp_check_out(@bid, 'Card', @msg);
SELECT @msg AS message;

SELECT b.booking_id, b.status AS booking_status,
       r.status AS room_status,
       p.payment_status, p.payment_date
FROM booking b
JOIN room r    ON r.room_id = b.room_id
JOIN payment p ON p.booking_id = b.booking_id
WHERE b.booking_id = @bid;

-- Remove the test booking (payment is removed by ON DELETE CASCADE)
DELETE FROM booking WHERE booking_id = @bid;

-- ------------------------------------------------------------
-- PART B. Two-session concurrency demo: same room, same dates
-- Open two MySQL clients (Session A and Session B).
-- ------------------------------------------------------------

-- SESSION A (run step by step)
-- SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- START TRANSACTION;
-- CALL sp_make_booking(3, 4, 3, '2026-12-20', '2026-12-23', 'Card',
--                      @bid_a, @msg_a);
-- SELECT @bid_a, @msg_a;
-- -- Do NOT commit yet. Session A holds the room row lock.
--
-- Now run Session B:

-- SESSION B
-- CALL sp_make_booking(4, 4, 4, '2026-12-21', '2026-12-24', 'Online',
--                      @bid_b, @msg_b);
-- -- Session B waits on Session A's lock.
-- -- After Session A commits, Session B runs the overlap check
-- -- and gets: Booking failed: room already booked (booking ...)
-- SELECT @bid_b, @msg_b;

-- SESSION A
-- COMMIT;
-- -- Clean up after the demo
-- DELETE FROM booking WHERE booking_id = @bid_a;

-- ------------------------------------------------------------
-- PART C. Recovery plan (commands are run from the operating system)
-- ------------------------------------------------------------
-- Full backup:
--   mysqldump -u root -p --single-transaction --routines --triggers \
--             hotel_booking_db > hotel_backup.sql
--
-- Check binary logging:
--   SHOW VARIABLES LIKE 'log_bin';
--
-- Point-in-time recovery steps:
--   1. Restore the last full backup:
--        mysql -u root -p hotel_booking_db < hotel_backup.sql
--   2. Apply binlog events after the backup time:
--        mysqlbinlog --start-datetime="2026-12-16 09:00:00" \
--            binlog.000001 binlog.000002 | mysql -u root -p hotel_booking_db
--   3. Check the data and application logs.
--
-- InnoDB keeps a redo log for crash recovery and an undo log for
-- rollback, so an interrupted transaction is recovered automatically
-- when the server starts again.
