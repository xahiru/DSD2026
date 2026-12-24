-- Repeatable demonstration data only. Password values below are deliberately
-- unusable placeholders and must never be treated as production hashes.
BEGIN;

INSERT INTO university.roles (role_name, description)
VALUES
    ('STUDENT', 'University student'),
    ('ADMIN', 'System administrator'),
    ('TECHNICIAN', 'Facility maintenance technician')
ON CONFLICT (role_name) DO NOTHING;

WITH seed_users AS (
    SELECT
        'STUDENT'::VARCHAR(50) AS role_name,
        (ARRAY['Amira', 'Omar', 'Lina', 'Yusuf', 'Maya', 'Adam', 'Nour', 'Zayn', 'Salma', 'Rami'])
            [((g - 1) % 10) + 1]
        || ' '
        || (ARRAY['Hassan', 'Ali', 'Karim', 'Mansour', 'Saleh', 'Khalid'])
            [((g - 1) % 6) + 1] AS full_name,
        format('student%s@university.edu', lpad(g::TEXT, 3, '0')) AS email,
        format('STUDEMO%s', lpad(g::TEXT, 3, '0')) AS student_number
    FROM generate_series(1, 30) AS g
    UNION ALL
    SELECT 'STUDENT', 'Ahmed Hassan', 'ahmed@university.edu', 'STU001'
    UNION ALL
    SELECT 'STUDENT', 'Sara Ali', 'sara@university.edu', 'STU002'
    UNION ALL
    SELECT 'ADMIN', 'Admin User', 'admin@university.edu', NULL
    UNION ALL
    SELECT 'ADMIN', 'Campus Administrator', 'admin2@university.edu', NULL
    UNION ALL
    SELECT 'TECHNICIAN', 'Mohamed Karim', 'technician@university.edu', NULL
    UNION ALL
    SELECT 'TECHNICIAN', 'Facility Technician 001', 'technician001@university.edu', NULL
    UNION ALL
    SELECT 'TECHNICIAN', 'Facility Technician 002', 'technician002@university.edu', NULL
    UNION ALL
    SELECT 'TECHNICIAN', 'Facility Technician 003', 'technician003@university.edu', NULL
)
INSERT INTO university.users (
    role_id, full_name, email, password_hash, student_number, account_status
)
SELECT
    r.role_id,
    su.full_name,
    su.email,
    'DEMO-ONLY-NOT-A-VALID-PASSWORD-HASH',
    su.student_number,
    'ACTIVE'
FROM seed_users AS su
JOIN university.roles AS r ON r.role_name = su.role_name
ON CONFLICT (email) DO NOTHING;

-- Replace only the known placeholders from the first demo seed.
UPDATE university.users
   SET password_hash = 'DEMO-ONLY-NOT-A-VALID-PASSWORD-HASH'
 WHERE email IN (
       'ahmed@university.edu',
       'sara@university.edu',
       'admin@university.edu',
       'technician@university.edu'
   )
   AND password_hash IN ('test_hash_1', 'test_hash_2', 'test_hash_3', 'test_hash_4');

UPDATE university.users
   SET student_number = 'STUDEMO' || SUBSTRING(email FROM 8 FOR 3)
 WHERE email LIKE 'student___@university.edu'
   AND student_number = 'STU' || SUBSTRING(email FROM 8 FOR 3);

INSERT INTO university.buildings (building_name, building_code, location, description)
VALUES
    ('Main Academic Building', 'BLD001', 'North Campus', 'Academic teaching and study rooms'),
    ('Library Building', 'BLD002', 'Central Campus', 'Library and collaborative study facilities'),
    ('Science and Technology Building', 'BLD003', 'East Campus', 'Science, technology, and project rooms')
ON CONFLICT (building_code) DO NOTHING;

INSERT INTO university.floors (building_id, floor_number, floor_name)
SELECT b.building_id, f.floor_number,
       CASE f.floor_number
           WHEN 1 THEN 'First Floor'
           WHEN 2 THEN 'Second Floor'
           ELSE 'Third Floor'
       END
FROM university.buildings AS b
CROSS JOIN generate_series(1, 3) AS f(floor_number)
WHERE b.building_code IN ('BLD001', 'BLD002', 'BLD003')
ON CONFLICT (building_id, floor_number) DO NOTHING;

INSERT INTO university.rooms (
    floor_id, room_name, room_code, room_type, capacity, status, description
)
SELECT
    f.floor_id,
    CASE WHEN g.room_number % 4 = 0
         THEN format('Collaboration Room %s', g.room_number)
         ELSE format('Study Room %s', g.room_number)
    END,
    format('R%s', 100 + g.room_number),
    CASE WHEN g.room_number % 4 = 0 THEN 'MEETING_ROOM' ELSE 'STUDY_ROOM' END,
    6 + (g.room_number % 4) * 4,
    'AVAILABLE',
    'Demonstration room for university study and facility reservations'
FROM generate_series(1, 16) AS g(room_number)
JOIN university.buildings AS b
  ON b.building_code = CASE
       WHEN g.room_number <= 6 THEN 'BLD001'
       WHEN g.room_number <= 12 THEN 'BLD002'
       ELSE 'BLD003'
     END
JOIN university.floors AS f
  ON f.building_id = b.building_id
 AND f.floor_number = ((g.room_number - 1) % 3) + 1
ON CONFLICT (room_code) DO NOTHING;

INSERT INTO university.facilities (facility_name, description)
VALUES
    ('WiFi', 'Wireless internet access'),
    ('Projector', 'Multimedia projector'),
    ('Whiteboard', 'Whiteboard for writing'),
    ('Air Conditioning', 'Air conditioning system'),
    ('Power Outlets', 'Electrical power outlets'),
    ('Video Conferencing', 'Video meeting equipment'),
    ('Accessible Entrance', 'Accessible room entrance')
ON CONFLICT (facility_name) DO NOTHING;

INSERT INTO university.room_facilities (room_id, facility_id, quantity)
SELECT r.room_id, f.facility_id,
       CASE WHEN f.facility_name = 'Power Outlets' THEN 4 ELSE 1 END
FROM university.rooms AS r
CROSS JOIN LATERAL (
    SELECT 'WiFi'::TEXT AS facility_name
    UNION ALL SELECT 'Whiteboard'
    UNION ALL SELECT 'Power Outlets'
    UNION ALL SELECT 'Projector' WHERE r.room_type = 'MEETING_ROOM'
) AS assigned_facilities
JOIN university.facilities AS f
  ON f.facility_name = assigned_facilities.facility_name
ON CONFLICT (room_id, facility_id) DO NOTHING;

WITH completed_slots AS (
    SELECT
        g AS slot_number,
        format('student%s@university.edu', lpad(g::TEXT, 3, '0')) AS email,
        format('R%s', 101 + ((g - 1) % 16)) AS room_code,
        TIMESTAMPTZ '2027-01-05 08:00:00+00'
            + ((g - 1) / 16) * INTERVAL '1 day' AS previous_start_at
    FROM generate_series(1, 30) AS g
    WHERE g % 5 = 4
)
UPDATE university.reservations AS reservation
   SET start_at = completed.previous_start_at - INTERVAL '2 months',
       end_at = completed.previous_start_at - INTERVAL '2 months' + INTERVAL '2 hours',
       created_at = completed.previous_start_at - INTERVAL '2 months' - INTERVAL '7 days'
  FROM completed_slots AS completed
  JOIN university.users AS student ON student.email = completed.email
  JOIN university.rooms AS room ON room.room_code = completed.room_code
 WHERE reservation.user_id = student.user_id
   AND reservation.room_id = room.room_id
   AND reservation.status = 'COMPLETED'
   AND reservation.start_at = completed.previous_start_at;

WITH reservation_slots AS (
    SELECT
        g AS slot_number,
        format('student%s@university.edu', lpad(g::TEXT, 3, '0')) AS email,
        format('R%s', 101 + ((g - 1) % 16)) AS room_code,
        CASE g % 5
            WHEN 0 THEN 'PENDING'
            WHEN 1 THEN 'CONFIRMED'
            WHEN 2 THEN 'CANCELLED'
            WHEN 3 THEN 'REJECTED'
            ELSE 'COMPLETED'
        END AS status,
        CASE WHEN g % 5 = 4
             THEN TIMESTAMPTZ '2026-11-05 08:00:00+00'
                    + ((g - 1) / 16) * INTERVAL '1 day'
             ELSE TIMESTAMPTZ '2027-01-05 08:00:00+00'
                    + ((g - 1) / 16) * INTERVAL '1 day'
        END AS start_at
    FROM generate_series(1, 30) AS g
)
INSERT INTO university.reservations (
    user_id, room_id, start_at, end_at, attendee_count, status, created_at
)
SELECT
    u.user_id,
    r.room_id,
    s.start_at,
    s.start_at + INTERVAL '2 hours',
    1 + (s.slot_number % 5),
    s.status,
    CASE WHEN s.status = 'COMPLETED'
         THEN s.start_at - INTERVAL '7 days'
         ELSE CURRENT_TIMESTAMP
    END
FROM reservation_slots AS s
JOIN university.users AS u ON u.email = s.email
JOIN university.rooms AS r ON r.room_code = s.room_code
WHERE NOT EXISTS (
    SELECT 1
    FROM university.reservations AS existing
    WHERE existing.user_id = u.user_id
      AND existing.room_id = r.room_id
      AND existing.start_at = s.start_at
);

INSERT INTO university.reservation_history (
    reservation_id, old_status, new_status, changed_by, changed_at
)
SELECT r.reservation_id, NULL, r.status, admin.user_id, r.created_at
FROM university.reservations AS r
JOIN university.users AS student ON student.user_id = r.user_id
JOIN university.users AS admin ON admin.email = 'admin@university.edu'
WHERE student.email LIKE 'student___@university.edu'
  AND (
      (r.start_at >= TIMESTAMPTZ '2027-01-05 00:00:00+00'
       AND r.start_at < TIMESTAMPTZ '2027-01-07 00:00:00+00')
      OR
      (r.start_at >= TIMESTAMPTZ '2026-11-05 00:00:00+00'
       AND r.start_at < TIMESTAMPTZ '2026-11-07 00:00:00+00'
       AND r.status = 'COMPLETED')
  )
  AND NOT EXISTS (
      SELECT 1
      FROM university.reservation_history AS h
      WHERE h.reservation_id = r.reservation_id
        AND h.old_status IS NULL
        AND h.changed_by = admin.user_id
  );

WITH requests AS (
    SELECT
        g AS request_number,
        format('R%s', 100 + g) AS room_code,
        format('student%s@university.edu', lpad(g::TEXT, 3, '0')) AS reporter_email,
        CASE WHEN g % 4 = 1 THEN 'technician@university.edu'
             ELSE format('technician%s@university.edu', lpad(((g - 1) % 4)::TEXT, 3, '0'))
        END AS technician_email,
        CASE g % 4
            WHEN 0 THEN 'OPEN'
            WHEN 1 THEN 'IN_PROGRESS'
            WHEN 2 THEN 'RESOLVED'
            ELSE 'CLOSED'
        END AS status,
        CASE g % 4
            WHEN 0 THEN 'LOW'
            WHEN 1 THEN 'MEDIUM'
            WHEN 2 THEN 'HIGH'
            ELSE 'URGENT'
        END AS priority
    FROM generate_series(1, 12) AS g
)
INSERT INTO university.maintenance_requests (
    room_id, reported_by, assigned_to, title, description, priority, status
)
SELECT
    room.room_id,
    reporter.user_id,
    technician.user_id,
    format('Demonstration request R%s', 100 + q.request_number),
    'Demonstration maintenance request for facilities workflow testing.',
    q.priority,
    q.status
FROM requests AS q
JOIN university.rooms AS room ON room.room_code = q.room_code
JOIN university.users AS reporter ON reporter.email = q.reporter_email
JOIN university.users AS technician ON technician.email = q.technician_email
WHERE NOT EXISTS (
    SELECT 1
    FROM university.maintenance_requests AS existing
    WHERE existing.room_id = room.room_id
      AND existing.reported_by = reporter.user_id
      AND existing.title = format('Demonstration request R%s', 100 + q.request_number)
);

INSERT INTO university.maintenance_logs (
    request_id, technician_id, action_description
)
SELECT mr.request_id, mr.assigned_to,
       'Initial inspection recorded for demonstration seed data.'
FROM university.maintenance_requests AS mr
WHERE mr.title LIKE 'Demonstration request R%'
  AND NOT EXISTS (
      SELECT 1
      FROM university.maintenance_logs AS ml
      WHERE ml.request_id = mr.request_id
        AND ml.technician_id = mr.assigned_to
        AND ml.action_description = 'Initial inspection recorded for demonstration seed data.'
  );

INSERT INTO university.notifications (user_id, title, message)
SELECT u.user_id,
       'Welcome',
       'Welcome to the University Smart Facility System demonstration.'
FROM university.users AS u
WHERE NOT EXISTS (
    SELECT 1
    FROM university.notifications AS n
    WHERE n.user_id = u.user_id
      AND n.title = 'Welcome'
);

COMMIT;

SELECT 'roles' AS table_name, COUNT(*) AS row_count FROM university.roles
UNION ALL SELECT 'users', COUNT(*) FROM university.users
UNION ALL SELECT 'buildings', COUNT(*) FROM university.buildings
UNION ALL SELECT 'floors', COUNT(*) FROM university.floors
UNION ALL SELECT 'rooms', COUNT(*) FROM university.rooms
UNION ALL SELECT 'facilities', COUNT(*) FROM university.facilities
UNION ALL SELECT 'room_facilities', COUNT(*) FROM university.room_facilities
UNION ALL SELECT 'reservations', COUNT(*) FROM university.reservations
UNION ALL SELECT 'reservation_history', COUNT(*) FROM university.reservation_history
UNION ALL SELECT 'maintenance_requests', COUNT(*) FROM university.maintenance_requests
UNION ALL SELECT 'maintenance_logs', COUNT(*) FROM university.maintenance_logs
UNION ALL SELECT 'notifications', COUNT(*) FROM university.notifications
ORDER BY table_name;
