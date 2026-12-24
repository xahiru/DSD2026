USE event_ticket_booking;

-- Stop before the first insert if this database already contains project data.
DROP PROCEDURE IF EXISTS seed_eventdesk_demo;
DELIMITER $$
CREATE PROCEDURE seed_eventdesk_demo()
seed: BEGIN
    DECLARE booking_ref BIGINT;
    DECLARE cancelled_id BIGINT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF EXISTS (SELECT 1 FROM venues) OR EXISTS (SELECT 1 FROM organizers)
       OR EXISTS (SELECT 1 FROM attendees) THEN
        SELECT 'The project already has data. No sample rows added.' AS message;
        LEAVE seed;
    END IF;

    START TRANSACTION;
    INSERT INTO venues (venue_id, venue_name, address) VALUES
    (1, 'Campus Auditorium', 'Yunnan University Campus'),
    (2, 'Innovation Hall', 'Chenggong, Kunming');

    INSERT INTO organizers (organizer_id, organizer_name, email) VALUES
    (1, 'Campus Events Club', 'events@example.test'),
    (2, 'Student Developers Club', 'developers@example.test');

    INSERT INTO attendees (attendee_id, full_name, email)
    WITH RECURSIVE numbers (n) AS (
        SELECT 1 UNION ALL SELECT n + 1 FROM numbers WHERE n < 60
    )
    SELECT n, CONCAT('Demo Attendee ', n), CONCAT('attendee', n, '@example.test')
    FROM numbers;

    INSERT INTO events (event_id, organizer_id, venue_id, event_name, starts_at, ends_at)
    WITH RECURSIVE numbers (n) AS (
        SELECT 1 UNION ALL SELECT n + 1 FROM numbers WHERE n < 400
    )
    SELECT n, 1 + MOD(n - 1, 2), 1 + MOD(n - 1, 2),
           CASE n WHEN 1 THEN 'Campus Music Night' WHEN 2 THEN 'Software Workshop'
                  WHEN 3 THEN 'Student Film Festival' ELSE CONCAT('Demo Event ', n) END,
           CURRENT_DATE + INTERVAL n DAY + INTERVAL 14 HOUR,
           CURRENT_DATE + INTERVAL n DAY + INTERVAL 16 HOUR
    FROM numbers;

    INSERT INTO ticket_types (ticket_type_id, event_id, type_name, unit_price, capacity, available)
    SELECT event_id, event_id, 'General', 30.00, 30, 30 FROM events;
    INSERT INTO ticket_types (ticket_type_id, event_id, type_name, unit_price, capacity, available)
    VALUES (401, 1, 'VIP', 80.00, 12, 12), (402, 2, 'Last Seat Demo', 50.00, 1, 1);
    COMMIT;

    -- Each booking procedure manages its own transaction.
    CALL book_tickets(1, 1, 2, booking_ref);
    CALL book_tickets(2, 1, 3, booking_ref);
    CALL book_tickets(3, 2, 1, cancelled_id);
    CALL book_tickets(4, 3, 4, booking_ref);
    CALL book_tickets(5, 401, 2, booking_ref);
    CALL cancel_booking(cancelled_id);
END$$
DELIMITER ;

CALL seed_eventdesk_demo();
DROP PROCEDURE seed_eventdesk_demo;

SELECT
    (SELECT COUNT(*) FROM venues) AS venues,
    (SELECT COUNT(*) FROM organizers) AS organizers,
    (SELECT COUNT(*) FROM attendees) AS attendees,
    (SELECT COUNT(*) FROM events) AS events,
    (SELECT COUNT(*) FROM ticket_types) AS ticket_types,
    (SELECT COUNT(*) FROM bookings) AS bookings,
    (SELECT COUNT(*) FROM booking_audit) AS audit_entries;
