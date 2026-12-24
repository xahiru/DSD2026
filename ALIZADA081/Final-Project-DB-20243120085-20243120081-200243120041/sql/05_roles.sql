USE event_ticket_booking;

CREATE ROLE IF NOT EXISTS 'event_catalog_reader', 'event_booking_clerk', 'event_auditor';
GRANT SELECT ON event_ticket_booking.event_catalog TO 'event_catalog_reader', 'event_booking_clerk';
GRANT EXECUTE ON PROCEDURE event_ticket_booking.book_tickets TO 'event_booking_clerk';
GRANT EXECUTE ON PROCEDURE event_ticket_booking.cancel_booking TO 'event_booking_clerk';
GRANT SELECT ON event_ticket_booking.booking_audit TO 'event_auditor';

SHOW GRANTS FOR 'event_catalog_reader';
SHOW GRANTS FOR 'event_booking_clerk';
SHOW GRANTS FOR 'event_auditor';
