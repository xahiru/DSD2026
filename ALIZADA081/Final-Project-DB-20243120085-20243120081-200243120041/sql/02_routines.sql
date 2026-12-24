USE event_ticket_booking;

-- Reapply 05_roles.sql after replacing these procedures.
DROP TRIGGER IF EXISTS audit_booking_status;
DROP PROCEDURE IF EXISTS book_tickets;
DROP PROCEDURE IF EXISTS cancel_booking;

DELIMITER $$
CREATE PROCEDURE book_tickets(
    IN p_attendee_id INT,
    IN p_ticket_type_id INT,
    IN p_quantity INT,
    OUT p_booking_id BIGINT
)
SQL SECURITY DEFINER
BEGIN
    DECLARE current_stock INT DEFAULT NULL;
    DECLARE current_price DECIMAL(10,2);
    DECLARE booked_event INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_booking_id = NULL;
    START TRANSACTION;
    IF p_quantity IS NULL OR p_quantity NOT BETWEEN 1 AND 10 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity must be between 1 and 10';
    END IF;

    SELECT available, unit_price, event_id INTO current_stock, current_price, booked_event
    FROM ticket_types WHERE ticket_type_id = p_ticket_type_id FOR UPDATE;

    IF current_stock IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ticket type does not exist';
    END IF;
    IF current_stock < p_quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient tickets';
    END IF;
    IF EXISTS (
        SELECT 1 FROM events WHERE event_id = booked_event AND starts_at <= CURRENT_TIMESTAMP
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event has already started';
    END IF;

    UPDATE ticket_types SET available = available - p_quantity
    WHERE ticket_type_id = p_ticket_type_id;

    INSERT INTO bookings (attendee_id, ticket_type_id, quantity, booked_unit_price)
    VALUES (p_attendee_id, p_ticket_type_id, p_quantity, current_price);
    SET p_booking_id = LAST_INSERT_ID();
    COMMIT;
END$$

CREATE PROCEDURE cancel_booking(IN p_booking_id BIGINT)
SQL SECURITY DEFINER
BEGIN
    DECLARE current_status VARCHAR(10) DEFAULT NULL;
    DECLARE booked_type INT;
    DECLARE booked_quantity INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT status, ticket_type_id, quantity
    INTO current_status, booked_type, booked_quantity
    FROM bookings WHERE booking_id = p_booking_id FOR UPDATE;

    IF current_status IS NULL OR current_status <> 'CONFIRMED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking must exist and be confirmed';
    END IF;

    UPDATE ticket_types SET available = available + booked_quantity
    WHERE ticket_type_id = booked_type;

    UPDATE bookings SET status = 'CANCELLED' WHERE booking_id = p_booking_id;
    COMMIT;
END$$

CREATE TRIGGER audit_booking_status
AFTER UPDATE ON bookings FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO booking_audit (booking_id, old_status, new_status)
        VALUES (NEW.booking_id, OLD.status, NEW.status);
    END IF;
END$$

DELIMITER ;
