-- ============================================================
-- Hotel Booking and Room Management System
-- File 04: Triggers, stored procedures and function
-- Run this file after 01 and 02 (or any time after 01).
-- ============================================================

USE hotel_booking_db;

DROP TRIGGER IF EXISTS trg_booking_before_insert;
DROP TRIGGER IF EXISTS trg_booking_room_status;
DROP PROCEDURE IF EXISTS sp_make_booking;
DROP PROCEDURE IF EXISTS sp_check_in;
DROP PROCEDURE IF EXISTS sp_check_out;
DROP FUNCTION IF EXISTS fn_stay_nights;

DELIMITER $$

-- ------------------------------------------------------------
-- Trigger 1: check dates before a new booking is inserted
-- ------------------------------------------------------------
CREATE TRIGGER trg_booking_before_insert
BEFORE INSERT ON booking
FOR EACH ROW
BEGIN
    IF NEW.check_out_date <= NEW.check_in_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-out date must be after check-in date';
    END IF;

    IF NEW.total_amount < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Booking amount cannot be negative';
    END IF;
END$$

-- ------------------------------------------------------------
-- Trigger 2: keep room.status in sync with booking.status
-- CheckedIn  -> room becomes Occupied
-- CheckedOut or Cancelled (from CheckedIn) -> room becomes Available
-- ------------------------------------------------------------
CREATE TRIGGER trg_booking_room_status
AFTER UPDATE ON booking
FOR EACH ROW
BEGIN
    IF NEW.status = 'CheckedIn' AND OLD.status <> 'CheckedIn' THEN
        UPDATE room
           SET status = 'Occupied'
         WHERE room_id = NEW.room_id;
    ELSEIF NEW.status = 'CheckedOut' AND OLD.status = 'CheckedIn' THEN
        UPDATE room
           SET status = 'Available'
         WHERE room_id = NEW.room_id;
    ELSEIF NEW.status = 'Cancelled' AND OLD.status = 'CheckedIn' THEN
        UPDATE room
           SET status = 'Available'
         WHERE room_id = NEW.room_id;
    END IF;
END$$

-- ------------------------------------------------------------
-- Function: number of nights between two dates
-- ------------------------------------------------------------
CREATE FUNCTION fn_stay_nights(p_check_in DATE, p_check_out DATE)
RETURNS INT
DETERMINISTIC
BEGIN
    RETURN DATEDIFF(p_check_out, p_check_in);
END$$

-- ------------------------------------------------------------
-- Procedure: sp_make_booking
-- Creates a booking and a pending payment in one transaction.
-- Steps:
--   1. Check dates, guest, room and staff.
--   2. Lock the room row with SELECT ... FOR UPDATE.
--   3. Check for overlapping active bookings.
--   4. Insert booking and pending payment.
-- ------------------------------------------------------------
CREATE PROCEDURE sp_make_booking(
    IN  p_guest_id   INT,
    IN  p_room_id    INT,
    IN  p_staff_id   INT,
    IN  p_check_in   DATE,
    IN  p_check_out  DATE,
    IN  p_method     ENUM('Cash','Card','Online'),
    OUT p_booking_id INT,
    OUT p_message    VARCHAR(200)
)
proc: BEGIN
    DECLARE v_price    DECIMAL(10,2);
    DECLARE v_nights   INT;
    DECLARE v_total    DECIMAL(10,2);
    DECLARE v_conflict INT DEFAULT NULL;
    DECLARE v_count    INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_booking_id = NULL;
        SET p_message = 'Booking failed: unexpected database error';
    END;

    SET p_booking_id = NULL;

    IF p_check_out <= p_check_in THEN
        SET p_message = 'Booking failed: check-out must be after check-in';
        LEAVE proc;
    END IF;

    START TRANSACTION;

    -- Check that guest and staff exist
    SELECT COUNT(*) INTO v_count FROM guest WHERE guest_id = p_guest_id;
    IF v_count = 0 THEN
        ROLLBACK;
        SET p_message = 'Booking failed: guest not found';
        LEAVE proc;
    END IF;

    SELECT COUNT(*) INTO v_count FROM staff WHERE staff_id = p_staff_id;
    IF v_count = 0 THEN
        ROLLBACK;
        SET p_message = 'Booking failed: staff not found';
        LEAVE proc;
    END IF;

    -- Lock the room row so two bookings for the same room wait for each other
    SELECT rt.base_price INTO v_price
      FROM room r
      JOIN room_type rt ON rt.room_type_id = r.room_type_id
     WHERE r.room_id = p_room_id
       FOR UPDATE;

    IF v_price IS NULL THEN
        ROLLBACK;
        SET p_message = 'Booking failed: room not found';
        LEAVE proc;
    END IF;

    -- A room under maintenance cannot be booked
    SELECT COUNT(*) INTO v_count
      FROM room
     WHERE room_id = p_room_id AND status = 'Maintenance';
    IF v_count > 0 THEN
        ROLLBACK;
        SET p_message = 'Booking failed: room is under maintenance';
        LEAVE proc;
    END IF;

    -- Overlap rule: old.check_in < new.check_out AND old.check_out > new.check_in
    SELECT booking_id INTO v_conflict
      FROM booking
     WHERE room_id = p_room_id
       AND status IN ('Booked', 'CheckedIn')
       AND check_in_date < p_check_out
       AND check_out_date > p_check_in
     LIMIT 1
     FOR UPDATE;

    IF v_conflict IS NOT NULL THEN
        ROLLBACK;
        SET p_message = CONCAT('Booking failed: room already booked (booking ',
                                v_conflict, ')');
        LEAVE proc;
    END IF;

    SET v_nights = DATEDIFF(p_check_out, p_check_in);
    SET v_total  = v_nights * v_price;

    INSERT INTO booking
        (guest_id, room_id, staff_id, check_in_date, check_out_date,
         status, total_amount)
    VALUES
        (p_guest_id, p_room_id, p_staff_id, p_check_in, p_check_out,
         'Booked', v_total);

    SET p_booking_id = LAST_INSERT_ID();

    INSERT INTO payment (booking_id, amount, method, payment_status)
    VALUES (p_booking_id, v_total, p_method, 'Pending');

    COMMIT;
    SET p_message = CONCAT('Booking created. Total amount: ', v_total);
END$$

-- ------------------------------------------------------------
-- Procedure: sp_check_in
-- Changes a Booked reservation to CheckedIn.
-- The trigger moves the room to Occupied.
-- ------------------------------------------------------------
CREATE PROCEDURE sp_check_in(
    IN  p_booking_id INT,
    OUT p_message    VARCHAR(200)
)
BEGIN
    DECLARE v_status VARCHAR(20) DEFAULT NULL;

    START TRANSACTION;

    SELECT status INTO v_status
      FROM booking
     WHERE booking_id = p_booking_id
       FOR UPDATE;

    IF v_status IS NULL THEN
        ROLLBACK;
        SET p_message = 'Check-in failed: booking not found';
    ELSEIF v_status <> 'Booked' THEN
        ROLLBACK;
        SET p_message = CONCAT('Check-in failed: booking status is ', v_status);
    ELSE
        UPDATE booking
           SET status = 'CheckedIn'
         WHERE booking_id = p_booking_id;
        COMMIT;
        SET p_message = 'Check-in completed';
    END IF;
END$$

-- ------------------------------------------------------------
-- Procedure: sp_check_out
-- Marks the booking as CheckedOut, marks the payment as Paid
-- and lets the trigger set the room back to Available.
-- ------------------------------------------------------------
CREATE PROCEDURE sp_check_out(
    IN  p_booking_id INT,
    IN  p_method     ENUM('Cash','Card','Online'),
    OUT p_message    VARCHAR(200)
)
BEGIN
    DECLARE v_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_amount DECIMAL(10,2);

    START TRANSACTION;

    SELECT status, total_amount INTO v_status, v_amount
      FROM booking
     WHERE booking_id = p_booking_id
       FOR UPDATE;

    IF v_status IS NULL THEN
        ROLLBACK;
        SET p_message = 'Check-out failed: booking not found';
    ELSEIF v_status <> 'CheckedIn' THEN
        ROLLBACK;
        SET p_message = CONCAT('Check-out failed: booking status is ', v_status);
    ELSE
        UPDATE booking
           SET status = 'CheckedOut'
         WHERE booking_id = p_booking_id;

        UPDATE payment
           SET payment_status = 'Paid',
               method = p_method,
               payment_date = NOW()
         WHERE booking_id = p_booking_id;

        COMMIT;
        SET p_message = CONCAT('Check-out completed. Amount paid: ', v_amount);
    END IF;
END$$

DELIMITER ;

-- Show created objects
SHOW TRIGGERS;
