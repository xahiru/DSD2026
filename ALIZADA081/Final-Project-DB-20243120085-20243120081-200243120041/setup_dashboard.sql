USE event_ticket_booking;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW desk_attendees AS
SELECT attendee_id, full_name FROM attendees;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW desk_bookings AS
SELECT b.booking_id, a.full_name, e.event_name, t.type_name, b.quantity,
       b.booked_unit_price * b.quantity AS booking_value, b.status, b.booked_at,
       b.attendee_id, e.starts_at, v.venue_name
FROM bookings b
JOIN attendees a ON a.attendee_id = b.attendee_id
JOIN ticket_types t ON t.ticket_type_id = b.ticket_type_id
JOIN events e ON e.event_id = t.event_id
JOIN venues v ON v.venue_id = e.venue_id;

CREATE ROLE IF NOT EXISTS 'event_desk_operator';
GRANT 'event_booking_clerk' TO 'event_desk_operator';
GRANT SELECT ON event_ticket_booking.desk_attendees TO 'event_desk_operator';
GRANT SELECT ON event_ticket_booking.desk_bookings TO 'event_desk_operator';
GRANT SELECT (venue_id, venue_name) ON event_ticket_booking.venues TO 'event_desk_operator';
GRANT SELECT (organizer_id, organizer_name) ON event_ticket_booking.organizers TO 'event_desk_operator';
GRANT INSERT (organizer_id, venue_id, event_name, starts_at, ends_at)
ON event_ticket_booking.events TO 'event_desk_operator';
GRANT INSERT (event_id, type_name, unit_price, capacity, available)
ON event_ticket_booking.ticket_types TO 'event_desk_operator';
