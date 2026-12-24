USE event_ticket_booking;

-- 1. Upcoming event catalog
SELECT * FROM event_catalog WHERE starts_at > NOW()
ORDER BY starts_at, unit_price, ticket_type_id LIMIT 15;

-- 2. Available ticket types for one event
SELECT type_name, unit_price, available FROM ticket_types
WHERE event_id = 1 AND available > 0 ORDER BY unit_price;

-- 3. Booking history for one attendee
SELECT b.booking_id, e.event_name, t.type_name, b.quantity, b.status,
       b.quantity * b.booked_unit_price AS booking_value
FROM bookings b JOIN ticket_types t ON t.ticket_type_id = b.ticket_type_id
JOIN events e ON e.event_id = t.event_id
WHERE b.attendee_id = 1 ORDER BY b.booked_at DESC;

-- 4. Confirmed ticket count and booking value per event, including zero sales
SELECT e.event_id, e.event_name, COALESCE(SUM(b.quantity), 0) AS tickets,
       COALESCE(SUM(b.quantity * b.booked_unit_price), 0) AS confirmed_value
FROM events e LEFT JOIN ticket_types t ON t.event_id = e.event_id
LEFT JOIN bookings b ON b.ticket_type_id = t.ticket_type_id AND b.status = 'CONFIRMED'
GROUP BY e.event_id, e.event_name ORDER BY tickets DESC, e.event_id LIMIT 10;

-- 5. Ticket types with no confirmed bookings
SELECT t.ticket_type_id, e.event_name, t.type_name
FROM ticket_types t JOIN events e ON e.event_id = t.event_id
WHERE NOT EXISTS (
    SELECT 1 FROM bookings b WHERE b.ticket_type_id = t.ticket_type_id
      AND b.status = 'CONFIRMED'
) ORDER BY t.ticket_type_id LIMIT 10;

-- 6. Venue schedule for the next seven days
SELECT v.venue_name, e.event_name, e.starts_at, e.ends_at
FROM events e JOIN venues v ON v.venue_id = e.venue_id
WHERE e.venue_id = 1 AND e.starts_at >= CURRENT_DATE
  AND e.starts_at < CURRENT_DATE + INTERVAL 7 DAY ORDER BY e.starts_at;

-- 7. Cancellation history from the trigger
SELECT booking_id, old_status, new_status, changed_at FROM booking_audit
ORDER BY changed_at DESC;

-- 8. Attendees who currently hold two or more tickets
SELECT a.attendee_id, a.full_name, SUM(b.quantity) AS confirmed_tickets
FROM attendees a JOIN bookings b ON b.attendee_id = a.attendee_id
WHERE b.status = 'CONFIRMED' GROUP BY a.attendee_id, a.full_name
HAVING SUM(b.quantity) >= 2 ORDER BY confirmed_tickets DESC, a.attendee_id;

-- 9. Inventory reconciliation. Expected result: zero rows.
SELECT t.ticket_type_id, t.capacity, t.available,
       COALESCE(SUM(b.quantity), 0) AS booked_quantity
FROM ticket_types t LEFT JOIN bookings b ON b.ticket_type_id = t.ticket_type_id
    AND b.status = 'CONFIRMED'
GROUP BY t.ticket_type_id, t.capacity, t.available
HAVING t.capacity <> t.available + COALESCE(SUM(b.quantity), 0);
