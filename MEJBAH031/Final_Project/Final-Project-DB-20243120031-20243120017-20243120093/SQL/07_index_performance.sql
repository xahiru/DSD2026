-- ============================================================
-- Hotel Booking and Room Management System
-- File 07: Index performance comparison
-- ============================================================
-- Test 1: booking report for one month (range search on dates).
-- Test 2: guest lookup by last name.
-- Each test shows EXPLAIN before and after the index is created.
-- ============================================================

USE hotel_booking_db;

-- ------------------------------------------------------------
-- TEST 1: monthly booking report
-- ------------------------------------------------------------

-- 1.1 BEFORE: drop the date index and look at the plan
DROP INDEX idx_booking_dates ON booking;
ANALYZE TABLE booking;

EXPLAIN
SELECT booking_id, room_id, guest_id, check_in_date, check_out_date, status
FROM booking
WHERE check_in_date >= '2026-06-01'
  AND check_in_date <  '2026-07-01';

EXPLAIN ANALYZE
SELECT booking_id, room_id, guest_id, check_in_date, check_out_date, status
FROM booking
WHERE check_in_date >= '2026-06-01'
  AND check_in_date <  '2026-07-01';

-- 1.2 AFTER: create the index on (check_in_date, check_out_date)
CREATE INDEX idx_booking_dates
    ON booking (check_in_date, check_out_date);
ANALYZE TABLE booking;

EXPLAIN
SELECT booking_id, room_id, guest_id, check_in_date, check_out_date, status
FROM booking
WHERE check_in_date >= '2026-06-01'
  AND check_in_date <  '2026-07-01';

EXPLAIN ANALYZE
SELECT booking_id, room_id, guest_id, check_in_date, check_out_date, status
FROM booking
WHERE check_in_date >= '2026-06-01'
  AND check_in_date <  '2026-07-01';

-- ------------------------------------------------------------
-- TEST 2: guest lookup by last name
-- ------------------------------------------------------------

-- 2.1 BEFORE: drop the name index
DROP INDEX idx_guest_name ON guest;
ANALYZE TABLE guest;

EXPLAIN
SELECT guest_id, first_name, last_name, email
FROM guest
WHERE last_name = 'Khan';

-- 2.2 AFTER: create the index on (last_name, first_name)
CREATE INDEX idx_guest_name ON guest (last_name, first_name);
ANALYZE TABLE guest;

EXPLAIN
SELECT guest_id, first_name, last_name, email
FROM guest
WHERE last_name = 'Khan';

-- Show all indexes on booking at the end
SHOW INDEX FROM booking;
