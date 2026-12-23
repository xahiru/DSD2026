BEGIN;

REVOKE CONNECT, TEMPORARY ON DATABASE university_smart_facility FROM PUBLIC;
GRANT CONNECT ON DATABASE university_smart_facility
    TO university_admin, university_db_admin, university_app, university_student, university_technician;

REVOKE ALL ON SCHEMA university FROM PUBLIC;
REVOKE ALL ON SCHEMA university_security FROM PUBLIC;
REVOKE ALL ON SCHEMA university_crypto FROM PUBLIC;
GRANT USAGE ON SCHEMA university
    TO university_admin, university_db_admin, university_app, university_student, university_technician;
GRANT USAGE ON SCHEMA university_security TO university_db_admin;
GRANT USAGE ON SCHEMA university_crypto TO university_db_admin;

REVOKE ALL ON ALL TABLES IN SCHEMA university FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA university FROM PUBLIC;

-- Public facility/building/room lookups are safe for students and technicians.
GRANT SELECT ON university.roles,
    university.buildings,
    university.floors,
    university.rooms,
    university.facilities,
    university.room_facilities
TO university_student, university_technician;

-- Students and the application see only their own profile and activity.
GRANT SELECT (user_id, role_id, full_name, email, student_number, account_status, created_at)
    ON university.users TO university_student;
GRANT SELECT ON university.reservations,
    university.reservation_history,
    university.notifications
TO university_student;
GRANT UPDATE (is_read) ON university.notifications TO university_student;
GRANT EXECUTE ON FUNCTION university.create_reservation(BIGINT, BIGINT, TIMESTAMPTZ, TIMESTAMPTZ, INTEGER)
    TO university_student;
GRANT EXECUTE ON FUNCTION university.cancel_reservation(BIGINT)
    TO university_student;
GRANT EXECUTE ON FUNCTION university.current_actor_id()
    TO university_student, university_technician, university_db_admin;
GRANT EXECUTE ON FUNCTION university.set_authenticated_actor(BIGINT, TIMESTAMPTZ, TEXT)
    TO university_student, university_technician, university_db_admin;

-- Technicians work only on maintenance data and room lookups.
GRANT SELECT ON university.maintenance_requests, university.maintenance_logs
    TO university_technician;
GRANT UPDATE (status) ON university.maintenance_requests TO university_technician;
GRANT INSERT (request_id, technician_id, action_description)
    ON university.maintenance_logs TO university_technician;

-- Row-level policies consume only an actor context verified by
-- set_authenticated_actor() using the private signing key.
ALTER TABLE university.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE university.reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE university.reservation_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE university.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE university.maintenance_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE university.maintenance_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS users_student_own ON university.users;
CREATE POLICY users_student_own ON university.users
    FOR SELECT TO university_student
    USING (user_id = university.current_actor_id());

DROP POLICY IF EXISTS reservations_student_own ON university.reservations;
CREATE POLICY reservations_student_own ON university.reservations
    FOR SELECT TO university_student
    USING (user_id = university.current_actor_id());

DROP POLICY IF EXISTS history_student_own ON university.reservation_history;
CREATE POLICY history_student_own ON university.reservation_history
    FOR SELECT TO university_student
    USING (EXISTS (
        SELECT 1
        FROM university.reservations AS r
        WHERE r.reservation_id = reservation_history.reservation_id
          AND r.user_id = university.current_actor_id()
    ));

DROP POLICY IF EXISTS notifications_student_own ON university.notifications;
CREATE POLICY notifications_student_own ON university.notifications
    FOR SELECT TO university_student
    USING (user_id = university.current_actor_id());

DROP POLICY IF EXISTS notifications_student_update_own ON university.notifications;
CREATE POLICY notifications_student_update_own ON university.notifications
    FOR UPDATE TO university_student
    USING (user_id = university.current_actor_id())
    WITH CHECK (user_id = university.current_actor_id());

DROP POLICY IF EXISTS maintenance_technician_read_queue ON university.maintenance_requests;
CREATE POLICY maintenance_technician_read_queue ON university.maintenance_requests
    FOR SELECT TO university_technician
    USING (assigned_to = university.current_actor_id() OR assigned_to IS NULL);

DROP POLICY IF EXISTS maintenance_technician_update_assigned ON university.maintenance_requests;
CREATE POLICY maintenance_technician_update_assigned ON university.maintenance_requests
    FOR UPDATE TO university_technician
    USING (assigned_to = university.current_actor_id())
    WITH CHECK (assigned_to = university.current_actor_id());

DROP POLICY IF EXISTS maintenance_logs_technician_read_assigned ON university.maintenance_logs;
CREATE POLICY maintenance_logs_technician_read_assigned ON university.maintenance_logs
    FOR SELECT TO university_technician
    USING (EXISTS (
        SELECT 1
        FROM university.maintenance_requests AS mr
        WHERE mr.request_id = maintenance_logs.request_id
          AND mr.assigned_to = university.current_actor_id()
    ));

DROP POLICY IF EXISTS maintenance_logs_technician_insert_assigned ON university.maintenance_logs;
CREATE POLICY maintenance_logs_technician_insert_assigned ON university.maintenance_logs
    FOR INSERT TO university_technician
    WITH CHECK (
        technician_id = university.current_actor_id()
        AND EXISTS (
            SELECT 1
            FROM university.maintenance_requests AS mr
            WHERE mr.request_id = maintenance_logs.request_id
              AND mr.assigned_to = university.current_actor_id()
        )
    );

COMMIT;

-- PostgreSQL protects the cluster bootstrap superuser from demotion. Transfer
-- project object ownership to the normal administrator login instead.
ALTER SCHEMA university OWNER TO university_db_admin;
ALTER SCHEMA university_security OWNER TO university_db_admin;

ALTER TABLE university_security.actor_signing_keys OWNER TO university_db_admin;

DO $$
DECLARE
    object_name RECORD;
BEGIN
    FOR object_name IN
        SELECT c.relname
        FROM pg_class AS c
        JOIN pg_namespace AS n ON n.oid = c.relnamespace
        WHERE n.nspname = 'university'
          AND c.relkind IN ('r', 'p')
    LOOP
        EXECUTE format(
            'ALTER TABLE university.%I OWNER TO university_db_admin',
            object_name.relname
        );
    END LOOP;
END;
$$;

ALTER FUNCTION university.current_actor_id() OWNER TO university_db_admin;
ALTER FUNCTION university.set_authenticated_actor(BIGINT, TIMESTAMPTZ, TEXT)
    OWNER TO university_db_admin;
ALTER FUNCTION university.create_reservation(BIGINT, BIGINT, TIMESTAMPTZ, TIMESTAMPTZ, INTEGER)
    OWNER TO university_db_admin;
ALTER FUNCTION university.cancel_reservation(BIGINT) OWNER TO university_db_admin;
ALTER FUNCTION university.log_reservation_status_change() OWNER TO university_db_admin;
ALTER FUNCTION university.enforce_reservation_capacity() OWNER TO university_db_admin;
ALTER FUNCTION university.prevent_room_capacity_below_reservations() OWNER TO university_db_admin;
