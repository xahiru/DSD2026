-- Run only in a disposable database. The transaction rolls the index DDL back.
BEGIN;

DROP INDEX IF EXISTS university.idx_reservation_history_changed_by;
DROP INDEX IF EXISTS university.idx_maintenance_logs_technician_id;
ANALYZE university.reservation_history;
ANALYZE university.maintenance_logs;

-- Find reservation history created by one user, before its FK index.
EXPLAIN (ANALYZE, BUFFERS, TIMING ON)
SELECT history_id, reservation_id, old_status, new_status, changed_at
FROM university.reservation_history
WHERE changed_by = (
    SELECT user_id FROM university.users WHERE email = 'admin@university.edu'
);

-- Find maintenance actions performed by one technician, before its FK index.
EXPLAIN (ANALYZE, BUFFERS, TIMING ON)
SELECT log_id, request_id, action_description, created_at
FROM university.maintenance_logs
WHERE technician_id = (
    SELECT user_id FROM university.users WHERE email = 'technician@university.edu'
);

CREATE INDEX idx_reservation_history_changed_by
    ON university.reservation_history (changed_by);
CREATE INDEX idx_maintenance_logs_technician_id
    ON university.maintenance_logs (technician_id);
ANALYZE university.reservation_history;
ANALYZE university.maintenance_logs;

-- Repeat the same queries after the indexes exist.
EXPLAIN (ANALYZE, BUFFERS, TIMING ON)
SELECT history_id, reservation_id, old_status, new_status, changed_at
FROM university.reservation_history
WHERE changed_by = (
    SELECT user_id FROM university.users WHERE email = 'admin@university.edu'
);

EXPLAIN (ANALYZE, BUFFERS, TIMING ON)
SELECT log_id, request_id, action_description, created_at
FROM university.maintenance_logs
WHERE technician_id = (
    SELECT user_id FROM university.users WHERE email = 'technician@university.edu'
);

ROLLBACK;
