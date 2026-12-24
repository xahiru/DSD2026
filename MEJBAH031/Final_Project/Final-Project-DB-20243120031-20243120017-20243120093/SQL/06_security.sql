-- ============================================================
-- Hotel Booking and Room Management System
-- File 06: Database security (roles, privileges, views)
-- Run this file after 01 and 02.
-- ============================================================

USE hotel_booking_db;

-- ------------------------------------------------------------
-- 1. Views that hide sensitive columns
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW v_available_rooms AS
SELECT r.room_id, r.room_number, r.floor,
       rt.type_name, rt.base_price, rt.max_guests
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE r.status = 'Available';

CREATE OR REPLACE VIEW v_guest_booking_summary AS
SELECT b.booking_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
       r.room_number,
       b.check_in_date,
       b.check_out_date,
       b.status,
       b.total_amount,
       p.payment_status
FROM booking b
JOIN guest g   ON g.guest_id = b.guest_id
JOIN room r    ON r.room_id = b.room_id
JOIN payment p ON p.booking_id = b.booking_id;

-- ------------------------------------------------------------
-- 2. Drop old accounts first (safe to re-run this file)
-- ------------------------------------------------------------
DROP USER IF EXISTS 'manager1'@'localhost';
DROP USER IF EXISTS 'reception1'@'localhost';
DROP USER IF EXISTS 'report_user'@'localhost';
DROP ROLE IF EXISTS 'manager_role';
DROP ROLE IF EXISTS 'receptionist_role';
DROP ROLE IF EXISTS 'report_role';

-- ------------------------------------------------------------
-- 3. Create roles
--    manager_role       : full control of hotel_booking_db
--    receptionist_role  : daily operations, no DELETE, no staff passwords
--    report_role        : read-only access to booking summary view
-- ------------------------------------------------------------
CREATE ROLE 'manager_role';
CREATE ROLE 'receptionist_role';
CREATE ROLE 'report_role';

-- Manager: all privileges on this database only
GRANT ALL PRIVILEGES ON hotel_booking_db.* TO 'manager_role';

-- Receptionist: can view guest/room data and create or update bookings.
-- No DELETE right, no access to staff.password_hash.
GRANT SELECT ON hotel_booking_db.room_type TO 'receptionist_role';
GRANT SELECT, UPDATE ON hotel_booking_db.room TO 'receptionist_role';
GRANT SELECT (guest_id, first_name, last_name, phone, country)
    ON hotel_booking_db.guest TO 'receptionist_role';
GRANT INSERT, UPDATE (first_name, last_name, phone, country) ON hotel_booking_db.guest TO 'receptionist_role';
GRANT SELECT, INSERT, UPDATE ON hotel_booking_db.booking TO 'receptionist_role';
GRANT SELECT, INSERT, UPDATE ON hotel_booking_db.payment TO 'receptionist_role';
GRANT SELECT (staff_id, full_name, role) ON hotel_booking_db.staff TO 'receptionist_role';
GRANT SELECT ON hotel_booking_db.v_available_rooms TO 'receptionist_role';
GRANT SELECT ON hotel_booking_db.v_guest_booking_summary TO 'receptionist_role';
GRANT EXECUTE ON PROCEDURE hotel_booking_db.sp_make_booking TO 'receptionist_role';
GRANT EXECUTE ON PROCEDURE hotel_booking_db.sp_check_in TO 'receptionist_role';
GRANT EXECUTE ON PROCEDURE hotel_booking_db.sp_check_out TO 'receptionist_role';
GRANT EXECUTE ON FUNCTION hotel_booking_db.fn_stay_nights TO 'receptionist_role';

-- Report user: summary view only, no table access
GRANT SELECT ON hotel_booking_db.v_guest_booking_summary TO 'report_role';

-- The receptionist role never receives DELETE, so it cannot remove rows.

-- ------------------------------------------------------------
-- 4. Create users and assign roles
-- ------------------------------------------------------------
CREATE USER 'manager1'@'localhost'    IDENTIFIED BY 'Mgr#Hotel2026';
CREATE USER 'reception1'@'localhost'  IDENTIFIED BY 'Rec#Hotel2026';
CREATE USER 'report_user'@'localhost' IDENTIFIED BY 'Rep#Hotel2026';

GRANT 'manager_role'      TO 'manager1'@'localhost';
GRANT 'receptionist_role' TO 'reception1'@'localhost';
GRANT 'report_role'       TO 'report_user'@'localhost';

SET DEFAULT ROLE ALL TO 'manager1'@'localhost';
SET DEFAULT ROLE ALL TO 'reception1'@'localhost';
SET DEFAULT ROLE ALL TO 'report_user'@'localhost';

-- ------------------------------------------------------------
-- 5. Check privileges
-- ------------------------------------------------------------
SHOW GRANTS FOR 'manager1'@'localhost';
SHOW GRANTS FOR 'reception1'@'localhost';
SHOW GRANTS FOR 'report_user'@'localhost';

-- ------------------------------------------------------------
-- 6. SQL injection prevention notes
-- ------------------------------------------------------------
-- The procedures use typed parameters, so input is never pasted
-- into a SQL string. The application must also use prepared
-- statements (for example, in Python mysql-connector):
--
--   cursor.execute(
--       "SELECT booking_id, status FROM booking WHERE guest_id = %s",
--       (user_input,)
--   )
--
-- Never build SQL with string concatenation or f-strings.
-- Also: least privilege (roles above), password hashing, and
-- input validation in the application layer.
