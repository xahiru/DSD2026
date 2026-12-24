-- Run as the project owner or bootstrap administrator after provisioned key.
-- All changes are rolled back when the script finishes.
BEGIN;

DO $$
DECLARE
    v_student_id BIGINT;
    v_other_student_id BIGINT;
    v_admin_id BIGINT;
    v_room_id BIGINT;
    v_reservation_id BIGINT;
    v_reservation_owner BIGINT;
    v_original_status VARCHAR(30);
    v_expiry_epoch BIGINT;
    v_expires_at TIMESTAMPTZ;
    v_actor_key BYTEA;
    v_signature TEXT;
BEGIN
    SELECT key_material
      INTO v_actor_key
      FROM university_security.actor_signing_keys
     WHERE key_name = 'actor-context';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Actor identity tests require a provisioned signing key';
    END IF;

    SELECT user_id INTO v_student_id
    FROM university.users
    WHERE email = 'student001@university.edu';
    SELECT user_id INTO v_other_student_id
    FROM university.users
    WHERE email = 'student002@university.edu';
    SELECT user_id INTO v_admin_id
    FROM university.users
    WHERE email = 'admin@university.edu';
    SELECT room_id INTO v_room_id
    FROM university.rooms
    WHERE room_code = 'R102';

    PERFORM pg_catalog.set_config('app.actor_user_id', '', TRUE);
    PERFORM pg_catalog.set_config('app.actor_expiry', '', TRUE);
    PERFORM pg_catalog.set_config('app.actor_signature', '', TRUE);

    IF university.current_actor_id() IS NOT NULL THEN
        RAISE EXCEPTION 'Missing actor context unexpectedly resolved to a user';
    END IF;

    BEGIN
        PERFORM university.create_reservation(
            v_student_id, v_room_id,
            TIMESTAMPTZ '2099-12-01 10:00:00+00',
            TIMESTAMPTZ '2099-12-01 11:00:00+00',
            1
        );
        RAISE EXCEPTION 'Expected reservation without actor context to fail';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;

    v_expiry_epoch :=
        FLOOR(EXTRACT(epoch FROM pg_catalog.clock_timestamp()))::BIGINT + 120;
    v_expires_at := pg_catalog.to_timestamp(v_expiry_epoch);
    v_signature := pg_catalog.encode(
        university_crypto.hmac(
            pg_catalog.convert_to(v_student_id::TEXT || ':' || v_expiry_epoch::TEXT, 'UTF8'),
            v_actor_key,
            'sha256'
        ),
        'hex'
    );
    PERFORM university.set_authenticated_actor(v_student_id, v_expires_at, v_signature);

    IF university.current_actor_id() IS DISTINCT FROM v_student_id THEN
        RAISE EXCEPTION 'Valid signed student actor did not resolve';
    END IF;

    BEGIN
        v_expiry_epoch :=
            FLOOR(EXTRACT(epoch FROM pg_catalog.clock_timestamp()))::BIGINT + 120;
        v_expires_at := pg_catalog.to_timestamp(v_expiry_epoch);
        v_signature := pg_catalog.encode(
            university_crypto.hmac(
                pg_catalog.convert_to('999999999:' || v_expiry_epoch::TEXT, 'UTF8'),
                v_actor_key,
                'sha256'
            ),
            'hex'
        );
        PERFORM university.set_authenticated_actor(999999999, v_expires_at, v_signature);
        RAISE EXCEPTION 'Expected unknown actor account to fail';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;

    BEGIN
        v_expiry_epoch :=
            FLOOR(EXTRACT(epoch FROM pg_catalog.clock_timestamp()))::BIGINT + 120;
        v_expires_at := pg_catalog.to_timestamp(v_expiry_epoch);
        PERFORM university.set_authenticated_actor(
            v_other_student_id, v_expires_at, '00'
        );
        RAISE EXCEPTION 'Expected an invalid actor signature to fail';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;

    PERFORM pg_catalog.set_config(
        'app.actor_user_id', v_other_student_id::TEXT, TRUE
    );
    BEGIN
        PERFORM university.current_actor_id();
        RAISE EXCEPTION 'Expected direct actor-GUC impersonation to fail';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;

    SELECT reservation_id, user_id, status
      INTO v_reservation_id, v_reservation_owner, v_original_status
      FROM university.reservations
     WHERE status = 'PENDING'
     ORDER BY reservation_id
     LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Actor identity tests require a pending reservation';
    END IF;

    PERFORM pg_catalog.set_config('app.actor_user_id', '', TRUE);
    PERFORM pg_catalog.set_config('app.actor_expiry', '', TRUE);
    PERFORM pg_catalog.set_config('app.actor_signature', '', TRUE);

    BEGIN
        UPDATE university.reservations
           SET status = 'CANCELLED'
         WHERE reservation_id = v_reservation_id;
        RAISE EXCEPTION 'Expected status change without actor to fail';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;

    IF (SELECT status FROM university.reservations
        WHERE reservation_id = v_reservation_id) IS DISTINCT FROM v_original_status THEN
        RAISE EXCEPTION 'Status changed despite missing actor context';
    END IF;

    v_expiry_epoch :=
        FLOOR(EXTRACT(epoch FROM pg_catalog.clock_timestamp()))::BIGINT + 120;
    v_expires_at := pg_catalog.to_timestamp(v_expiry_epoch);
    v_signature := pg_catalog.encode(
        university_crypto.hmac(
            pg_catalog.convert_to(v_admin_id::TEXT || ':' || v_expiry_epoch::TEXT, 'UTF8'),
            v_actor_key,
            'sha256'
        ),
        'hex'
    );
    PERFORM university.set_authenticated_actor(v_admin_id, v_expires_at, v_signature);

    UPDATE university.reservations
       SET status = 'CANCELLED'
     WHERE reservation_id = v_reservation_id;

    IF NOT EXISTS (
        SELECT 1
        FROM university.reservation_history
        WHERE reservation_id = v_reservation_id
          AND old_status = v_original_status
          AND new_status = 'CANCELLED'
          AND changed_by = v_admin_id
    ) THEN
        RAISE EXCEPTION 'Administrative status change was not attributed to the admin actor';
    END IF;
END;
$$;

SET LOCAL ROLE university_app;
DO $$
DECLARE
    expiry_epoch BIGINT;
BEGIN
    expiry_epoch :=
        FLOOR(EXTRACT(epoch FROM pg_catalog.clock_timestamp()))::BIGINT + 120;
    PERFORM pg_catalog.set_config('app.actor_user_id', '1', TRUE);
    PERFORM pg_catalog.set_config('app.actor_expiry', expiry_epoch::TEXT, TRUE);
    PERFORM pg_catalog.set_config('app.actor_signature', '00', TRUE);

    BEGIN
        PERFORM university.create_reservation(
            1, 1,
            TIMESTAMPTZ '2099-12-02 10:00:00+00',
            TIMESTAMPTZ '2099-12-02 11:00:00+00',
            1
        );
        RAISE EXCEPTION 'Expected application-role actor impersonation to fail';
    EXCEPTION
        WHEN insufficient_privilege THEN
            NULL;
    END;
END;
$$;

RESET ROLE;

WITH actor_token AS (
    SELECT
        u.user_id,
        FLOOR(EXTRACT(epoch FROM pg_catalog.clock_timestamp()))::BIGINT + 120 AS expiry_epoch,
        key.key_material
    FROM university.users AS u
    CROSS JOIN university_security.actor_signing_keys AS key
    WHERE u.email = 'student001@university.edu'
      AND key.key_name = 'actor-context'
)
SELECT university.set_authenticated_actor(
    actor_token.user_id,
    pg_catalog.to_timestamp(actor_token.expiry_epoch),
    pg_catalog.encode(
        university_crypto.hmac(
            pg_catalog.convert_to(
                actor_token.user_id::TEXT || ':' || actor_token.expiry_epoch::TEXT,
                'UTF8'
            ),
            actor_token.key_material,
            'sha256'
        ),
        'hex'
    )
)
FROM actor_token;

SET LOCAL ROLE university_app;
DO $$
DECLARE
    actor_id BIGINT;
    room_id BIGINT;
    new_reservation_id BIGINT;
BEGIN
    SELECT u.user_id
      INTO actor_id
      FROM university.users AS u
     WHERE u.email = 'student001@university.edu';
    SELECT r.room_id
      INTO room_id
      FROM university.rooms AS r
     WHERE r.room_code = 'R116';

    new_reservation_id := university.create_reservation(
        actor_id,
        room_id,
        TIMESTAMPTZ '2096-06-10 10:00:00+00',
        TIMESTAMPTZ '2096-06-10 11:00:00+00',
        1
    );

    IF NOT EXISTS (
        SELECT 1
        FROM university.reservations AS r
        WHERE r.reservation_id = new_reservation_id
          AND r.user_id = actor_id
    ) THEN
        RAISE EXCEPTION 'Application role could not create/read its own reservation';
    END IF;
END;
$$;

ROLLBACK;
SELECT 'signed actor, missing/invalid actor, application access/impersonation, and administrative attribution tests passed' AS result;
