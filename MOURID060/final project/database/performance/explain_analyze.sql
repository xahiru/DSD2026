-- Refresh statistics after loading representative seed data.
ANALYZE university.reservations;
ANALYZE university.maintenance_requests;

-- Reservation search by room and date window.
EXPLAIN (ANALYZE, BUFFERS, TIMING ON)
SELECT reservation_id, start_at, end_at
FROM university.reservations
WHERE room_id = (SELECT room_id FROM university.rooms WHERE room_code = 'R101')
  AND start_at >= TIMESTAMPTZ '2027-01-05 00:00:00+00'
  AND start_at < TIMESTAMPTZ '2027-01-07 00:00:00+00'
ORDER BY start_at;

-- Maintenance queue filter and newest-first ordering.
EXPLAIN (ANALYZE, BUFFERS, TIMING ON)
SELECT request_id, title, created_at
FROM university.maintenance_requests
WHERE status = 'OPEN'
ORDER BY created_at DESC
LIMIT 10;
