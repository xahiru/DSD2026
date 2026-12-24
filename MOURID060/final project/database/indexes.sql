

CREATE INDEX IF NOT EXISTS idx_reservations_room_start_end
    ON university.reservations (room_id, start_at, end_at);

CREATE INDEX IF NOT EXISTS idx_maintenance_requests_status_created_at
    ON university.maintenance_requests (status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_reservation_history_changed_by
    ON university.reservation_history (changed_by);

CREATE INDEX IF NOT EXISTS idx_maintenance_logs_technician_id
    ON university.maintenance_logs (technician_id);
