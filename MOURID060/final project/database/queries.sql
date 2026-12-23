-- 1. Room inventory with building and floor.
SELECT b.building_name, f.floor_number, r.room_code, r.room_name,
       r.room_type, r.capacity, r.status
FROM university.rooms AS r
JOIN university.floors AS f ON f.floor_id = r.floor_id
JOIN university.buildings AS b ON b.building_id = f.building_id
ORDER BY b.building_name, f.floor_number, r.room_code;

-- 2. Available rooms matching a minimum capacity and room type.
SELECT r.room_id, r.room_code, r.room_name, r.capacity
FROM university.rooms AS r
WHERE r.status = 'AVAILABLE'
  AND r.capacity >= 8
  AND r.room_type = 'STUDY_ROOM'
ORDER BY r.capacity, r.room_code;

-- 3. Reservations for one student (replace the demonstration email as needed).
SELECT r.reservation_id, room.room_code, r.start_at, r.end_at,
       r.attendee_count, r.status
FROM university.reservations AS r
JOIN university.rooms AS room ON room.room_id = r.room_id
JOIN university.users AS u ON u.user_id = r.user_id
WHERE u.email = 'student001@university.edu'
ORDER BY r.start_at DESC;

-- 4. Most frequently reserved rooms.
SELECT room.room_code, room.room_name, COUNT(*) AS reservation_count
FROM university.reservations AS r
JOIN university.rooms AS room ON room.room_id = r.room_id
GROUP BY room.room_id, room.room_code, room.room_name
ORDER BY reservation_count DESC, room.room_code
LIMIT 10;

-- 5. Reservation totals and share by status.
SELECT status, COUNT(*) AS reservation_count,
       ROUND(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0), 2) AS percent_of_total
FROM university.reservations
GROUP BY status
ORDER BY reservation_count DESC, status;

-- 6. Facilities available in each room.
SELECT room.room_code, room.room_name, facility.facility_name, rf.quantity
FROM university.room_facilities AS rf
JOIN university.rooms AS room ON room.room_id = rf.room_id
JOIN university.facilities AS facility ON facility.facility_id = rf.facility_id
ORDER BY room.room_code, facility.facility_name;

-- 7. Maintenance requests with reporter and assigned technician.
SELECT mr.request_id, room.room_code, mr.title, mr.priority, mr.status,
       reporter.full_name AS reported_by,
       technician.full_name AS assigned_to, mr.created_at
FROM university.maintenance_requests AS mr
JOIN university.rooms AS room ON room.room_id = mr.room_id
JOIN university.users AS reporter ON reporter.user_id = mr.reported_by
LEFT JOIN university.users AS technician ON technician.user_id = mr.assigned_to
ORDER BY mr.created_at DESC, mr.request_id;

-- 8. Maintenance action history.
SELECT mr.request_id, mr.title, ml.created_at, technician.full_name AS technician,
       ml.action_description
FROM university.maintenance_logs AS ml
JOIN university.maintenance_requests AS mr ON mr.request_id = ml.request_id
JOIN university.users AS technician ON technician.user_id = ml.technician_id
ORDER BY ml.created_at DESC, ml.log_id;

-- 9. Unread notifications for one user.
SELECT n.notification_id, n.title, n.message, n.created_at
FROM university.notifications AS n
JOIN university.users AS u ON u.user_id = n.user_id
WHERE u.email = 'student001@university.edu'
  AND n.is_read = FALSE
ORDER BY n.created_at DESC;

-- 10. Room utilization by booked active hours (sample window).
SELECT room.room_code,
       COALESCE(SUM(EXTRACT(EPOCH FROM (r.end_at - r.start_at)) / 3600), 0)::NUMERIC(10,2)
           AS reserved_hours,
       COUNT(r.reservation_id) AS active_reservations
FROM university.rooms AS room
LEFT JOIN university.reservations AS r
  ON r.room_id = room.room_id
 AND r.status IN ('PENDING', 'CONFIRMED')
 AND r.start_at >= TIMESTAMPTZ '2027-01-05 00:00:00+00'
 AND r.start_at < TIMESTAMPTZ '2027-01-07 00:00:00+00'
GROUP BY room.room_id, room.room_code
ORDER BY reserved_hours DESC, room.room_code;

-- 11. Subquery: rooms with more reservations than the average room.
SELECT room_code, reservation_count
FROM (
    SELECT room.room_code, COUNT(r.reservation_id) AS reservation_count
    FROM university.rooms AS room
    LEFT JOIN university.reservations AS r ON r.room_id = room.room_id
    GROUP BY room.room_id, room.room_code
) AS room_totals
WHERE reservation_count > (
    SELECT AVG(reservation_count::NUMERIC)
    FROM (
        SELECT COUNT(r.reservation_id) AS reservation_count
        FROM university.rooms AS room
        LEFT JOIN university.reservations AS r ON r.room_id = room.room_id
        GROUP BY room.room_id
    ) AS average_room_totals
)
ORDER BY reservation_count DESC, room_code;

-- 12. Parameterized room search example (safe values are bound at EXECUTE).
PREPARE find_rooms_by_capacity_and_type(INTEGER, VARCHAR) AS
SELECT room_id, room_code, room_name, capacity
FROM university.rooms
WHERE status = 'AVAILABLE'
  AND capacity >= $1
  AND room_type = $2
ORDER BY capacity, room_code;

EXECUTE find_rooms_by_capacity_and_type(8, 'STUDY_ROOM');
DEALLOCATE find_rooms_by_capacity_and_type;
