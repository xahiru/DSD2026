USE event_ticket_booking;

-- Bind the search text as data. Quote characters cannot change the statement.
PREPARE search_events FROM
'SELECT event_id, event_name, starts_at, type_name, available
 FROM event_catalog WHERE event_name = ? ORDER BY starts_at';

SET @search_text = 'Campus Music Night';
EXECUTE search_events USING @search_text;

-- A quote in ordinary user input remains part of the bound value.
SET @search_text = 'Students'' Welcome Night';
EXECUTE search_events USING @search_text;
DEALLOCATE PREPARE search_events;
