-- Run as university_admin after security/roles.sql and security/privileges.sql.
SELECT
    has_column_privilege('university_student', 'university.users', 'password_hash', 'SELECT')
        AS student_can_read_password_hash,
    has_column_privilege('university_student', 'university.users', 'email', 'SELECT')
        AS student_can_read_own_email,
    has_table_privilege('university_student', 'university.maintenance_requests', 'SELECT')
        AS student_can_read_maintenance,
    has_table_privilege('university_technician', 'university.users', 'SELECT')
        AS technician_can_read_user_table,
    has_column_privilege('university_technician', 'university.maintenance_requests', 'status', 'UPDATE')
        AS technician_can_update_request_status,
    has_table_privilege(
        'university_app', 'university_security.actor_signing_keys', 'SELECT'
    ) AS app_can_read_actor_key,
    has_schema_privilege('university_app', 'university_crypto', 'USAGE')
        AS app_can_use_crypto_schema;

DO $$
BEGIN
    IF has_column_privilege(
        'university_student', 'university.users', 'password_hash', 'SELECT'
    ) THEN
        RAISE EXCEPTION 'Student role must not read password_hash';
    END IF;

    IF has_table_privilege(
        'university_student', 'university.maintenance_requests', 'SELECT'
    ) THEN
        RAISE EXCEPTION 'Student role must not read maintenance requests';
    END IF;

    IF has_table_privilege(
        'university_technician', 'university.users', 'SELECT'
    ) THEN
        RAISE EXCEPTION 'Technician role must not read the users table';
    END IF;

    IF NOT has_column_privilege(
        'university_technician', 'university.maintenance_requests', 'status', 'UPDATE'
    ) THEN
        RAISE EXCEPTION 'Technician must be able to update maintenance status';
    END IF;

    IF has_table_privilege(
        'university_app', 'university_security.actor_signing_keys', 'SELECT'
    ) THEN
        RAISE EXCEPTION 'Application role must not read the actor-signing key';
    END IF;

    IF has_schema_privilege('university_app', 'university_crypto', 'USAGE') THEN
        RAISE EXCEPTION 'Application role must not use the private crypto schema';
    END IF;

    IF (SELECT rolsuper FROM pg_roles WHERE rolname = 'university_db_admin') THEN
        RAISE EXCEPTION 'Project administrator must not be a superuser';
    END IF;
END;
$$;

-- Check RLS under the student role using a backend-signed, short-lived context.
BEGIN;
DO $$
DECLARE
    actor_id BIGINT;
    expiry_epoch BIGINT;
    expiry_at TIMESTAMPTZ;
    actor_key BYTEA;
    signature TEXT;
BEGIN
    SELECT user_id INTO actor_id
    FROM university.users
    WHERE email = 'student001@university.edu';
    SELECT key_material INTO actor_key
    FROM university_security.actor_signing_keys
    WHERE key_name = 'actor-context';
    expiry_epoch := FLOOR(EXTRACT(epoch FROM pg_catalog.clock_timestamp()))::BIGINT + 120;
    expiry_at := pg_catalog.to_timestamp(expiry_epoch);
    signature := pg_catalog.encode(
        university_crypto.hmac(
            pg_catalog.convert_to(actor_id::TEXT || ':' || expiry_epoch::TEXT, 'UTF8'),
            actor_key,
            'sha256'
        ),
        'hex'
    );
    PERFORM university.set_authenticated_actor(actor_id, expiry_at, signature);
END;
$$;
SET LOCAL ROLE university_student;
SELECT COUNT(*) AS visible_profiles FROM university.users;
SELECT COUNT(*) AS visible_reservations FROM university.reservations;
SELECT COUNT(*) AS visible_notifications FROM university.notifications;
ROLLBACK;

BEGIN;
DO $$
DECLARE
    actor_id BIGINT;
    expiry_epoch BIGINT;
    expiry_at TIMESTAMPTZ;
    actor_key BYTEA;
    signature TEXT;
BEGIN
    SELECT user_id INTO actor_id
    FROM university.users
    WHERE email = 'technician001@university.edu';
    SELECT key_material INTO actor_key
    FROM university_security.actor_signing_keys
    WHERE key_name = 'actor-context';
    expiry_epoch := FLOOR(EXTRACT(epoch FROM pg_catalog.clock_timestamp()))::BIGINT + 120;
    expiry_at := pg_catalog.to_timestamp(expiry_epoch);
    signature := pg_catalog.encode(
        university_crypto.hmac(
            pg_catalog.convert_to(actor_id::TEXT || ':' || expiry_epoch::TEXT, 'UTF8'),
            actor_key,
            'sha256'
        ),
        'hex'
    );
    PERFORM university.set_authenticated_actor(actor_id, expiry_at, signature);
END;
$$;
SET LOCAL ROLE university_technician;
SELECT COUNT(*) AS visible_maintenance_queue
FROM university.maintenance_requests;
SELECT COUNT(*) AS visible_assigned_logs
FROM university.maintenance_logs;
ROLLBACK;

-- Role membership does not grant SUPERUSER or database creation privileges.
SELECT rolname, rolsuper, rolcreatedb, rolcreaterole, rolcanlogin
FROM pg_roles
WHERE rolname IN (
    'university_admin', 'university_db_admin', 'university_app', 'university_student',
    'university_technician', 'university_restore_operator'
)
ORDER BY rolname;

BEGIN;
SET LOCAL ROLE university_student;
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT password_hash FROM university.users LIMIT 1';
        RAISE EXCEPTION 'Student unexpectedly read password_hash';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;

    BEGIN
        EXECUTE 'SELECT request_id FROM university.maintenance_requests LIMIT 1';
        RAISE EXCEPTION 'Student unexpectedly read maintenance requests';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;

    BEGIN
        EXECUTE 'UPDATE university.reservations SET status = status';
        RAISE EXCEPTION 'Student unexpectedly updated reservations';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;
END;
$$;
ROLLBACK;

BEGIN;
SET LOCAL ROLE university_technician;
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT user_id FROM university.users LIMIT 1';
        RAISE EXCEPTION 'Technician unexpectedly read the users table';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;
END;
$$;
ROLLBACK;

BEGIN;
SET LOCAL ROLE university_app;
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT key_material FROM university_security.actor_signing_keys';
        RAISE EXCEPTION 'Application unexpectedly read the actor-signing key';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;

    BEGIN
        EXECUTE 'SELECT university_crypto.digest(''test'', ''sha256'')';
        RAISE EXCEPTION 'Application unexpectedly used the private crypto schema';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;
END;
$$;
ROLLBACK;

SELECT 'restricted reads, writes, and actor-key access were denied as expected' AS result;
