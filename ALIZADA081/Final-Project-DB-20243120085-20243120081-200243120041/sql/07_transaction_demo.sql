USE event_ticket_booking;
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT @@session.transaction_isolation;
SET @demo_booking = NULL;

SELECT available FROM ticket_types WHERE ticket_type_id = 1;
CALL book_tickets(6, 1, 2, @demo_booking);
SELECT @demo_booking AS booking_id, available FROM ticket_types WHERE ticket_type_id = 1;

CALL cancel_booking(@demo_booking);
SELECT available FROM ticket_types WHERE ticket_type_id = 1;
SELECT * FROM booking_audit WHERE booking_id = @demo_booking;

-- Run each failure case individually and expect an error.
-- CALL cancel_booking(@demo_booking); -- cannot cancel a second time
-- CALL book_tickets(6, 402, 2, @too_many); -- only one ticket exists
-- CALL book_tickets(999999, 1, 1, @invalid_attendee); -- FK error after stock UPDATE
-- After the FK error, verify inventory returned to its value before the CALL.
-- SELECT available FROM ticket_types WHERE ticket_type_id = 1;
