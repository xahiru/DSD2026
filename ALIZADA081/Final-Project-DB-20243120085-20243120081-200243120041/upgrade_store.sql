USE event_ticket_booking;

CREATE TABLE IF NOT EXISTS customer_accounts (
    attendee_id INT PRIMARY KEY,
    password_hash VARCHAR(255) NOT NULL,
    FOREIGN KEY (attendee_id) REFERENCES attendees(attendee_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS booking_payments (
    booking_id BIGINT PRIMARY KEY,
    checkout_key CHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL UNIQUE,
    method ENUM('DEMO_CARD', 'AT_VENUE') NOT NULL,
    amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id)
) ENGINE=InnoDB;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW customer_signins AS
SELECT a.attendee_id, a.email, c.password_hash
FROM customer_accounts c JOIN attendees a ON a.attendee_id = c.attendee_id;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW checkout_details AS
SELECT b.booking_id, b.attendee_id, p.method, p.amount,
       CASE
           WHEN b.status = 'CANCELLED' THEN 'VOID'
           WHEN p.method = 'DEMO_CARD' THEN 'SIMULATED'
           ELSE 'DUE AT VENUE'
       END AS payment_status
FROM booking_payments p JOIN bookings b ON b.booking_id = p.booking_id;

DROP PROCEDURE IF EXISTS customer_checkout;
DELIMITER $$
CREATE PROCEDURE customer_checkout(
    IN p_attendee INT, IN p_type INT, IN p_quantity INT,
    IN p_method VARCHAR(20), IN p_key CHAR(32), OUT p_booking BIGINT
)
SQL SECURITY DEFINER
checkout: BEGIN
    DECLARE stock INT DEFAULT NULL;
    DECLARE price DECIMAL(10,2);
    DECLARE booked_event INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_booking = NULL;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    START TRANSACTION;

    IF p_quantity IS NULL OR p_quantity NOT BETWEEN 1 AND 10
       OR p_method IS NULL OR p_method NOT IN ('DEMO_CARD', 'AT_VENUE')
       OR p_key IS NULL OR p_key NOT REGEXP '^[0-9a-f]{32}$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid checkout details';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM customer_accounts WHERE attendee_id = p_attendee) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Customer account required';
    END IF;

    SELECT available, unit_price, event_id INTO stock, price, booked_event
    FROM ticket_types WHERE ticket_type_id = p_type FOR UPDATE;
    IF stock IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ticket type does not exist';
    END IF;

    -- A retry must return its original order even if it took the last ticket.
    SET p_booking = (
        SELECT b.booking_id
        FROM booking_payments p JOIN bookings b ON b.booking_id = p.booking_id
        WHERE p.checkout_key = p_key AND b.attendee_id = p_attendee
          AND b.ticket_type_id = p_type AND b.quantity = p_quantity AND p.method = p_method
    );
    IF p_booking IS NOT NULL THEN
        COMMIT;
        LEAVE checkout;
    END IF;

    IF EXISTS (SELECT 1 FROM booking_payments WHERE checkout_key = p_key) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Checkout details changed. Open a new checkout.';
    END IF;
    IF stock < p_quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient tickets';
    END IF;
    IF EXISTS (
        SELECT 1 FROM events WHERE event_id = booked_event AND starts_at <= CURRENT_TIMESTAMP
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event has already started';
    END IF;

    UPDATE ticket_types SET available = available - p_quantity WHERE ticket_type_id = p_type;
    INSERT INTO bookings (attendee_id, ticket_type_id, quantity, booked_unit_price)
    VALUES (p_attendee, p_type, p_quantity, price);
    SET p_booking = LAST_INSERT_ID();
    INSERT INTO booking_payments (booking_id, checkout_key, method, amount)
    VALUES (p_booking, p_key, p_method, price * p_quantity);
    COMMIT;
END$$
DELIMITER ;

GRANT SELECT ON event_ticket_booking.customer_signins TO 'event_desk_operator';
GRANT SELECT ON event_ticket_booking.checkout_details TO 'event_desk_operator';
GRANT INSERT (full_name, email) ON event_ticket_booking.attendees TO 'event_desk_operator';
GRANT INSERT ON event_ticket_booking.customer_accounts TO 'event_desk_operator';
GRANT EXECUTE ON PROCEDURE event_ticket_booking.customer_checkout TO 'event_desk_operator';
