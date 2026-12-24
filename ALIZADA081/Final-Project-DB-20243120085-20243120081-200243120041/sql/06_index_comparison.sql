USE event_ticket_booking;
ANALYZE TABLE events;

-- Seed puts each benchmark event on a different day. Compare the same
-- predicate and projection, with the date index excluded and then enabled.
SET @start_time = (SELECT starts_at FROM events WHERE event_id = 200);
SET @end_time = @start_time + INTERVAL 1 DAY;

EXPLAIN ANALYZE
SELECT event_id, event_name, starts_at FROM events IGNORE INDEX (idx_events_start)
WHERE starts_at >= @start_time AND starts_at < @end_time;

EXPLAIN ANALYZE
SELECT event_id, event_name, starts_at FROM events FORCE INDEX (idx_events_start)
WHERE starts_at >= @start_time AND starts_at < @end_time;
