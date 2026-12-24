-- Tests successful booking/cancellation and expected business-rule failures.
DO $$
DECLARE
    v_user_id BIGINT;
    v_other_user_id BIGINT;
    v_room_id BIGINT;
    v_reservation_id BIGINT;
    v_existing_start TIMESTAMPTZ;
    v_existing_end TIMESTAMPTZ;
    v_message TEXT;
    v_actor_key BYTEA;
    v_expires_at TIMESTAMPTZ;
    v_expiry_epoch BIGINT;
    v_signature TEXT;
BEGIN
    SELECT user_id INTO v_user_id
    FROM university.users
    WHERE email = 'student001@university.edu';
    SELECT user_id INTO v_other_user_id
    FROM university.users
    WHERE email = 'student002@university.edu';
    SELECT room_id INTO v_room_id
    FROM university.rooms
    WHERE room_code = 'R102';

    SELECT key_material INTO v_actor_key
    FROM university_security.actor_signing_keys
    WHERE key_name = 'actor-context';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Function test requires the actor-signing key';
    END IF;

    v_expires_at := pg_catalog.clock_timestamp() + INTERVAL '2 minutes';
    v_expiry_epoch := EXTRACT(epoch FROM v_expires_at)::BIGINT;
    v_signature := pg_catalog.encode(
        university_crypto.hmac(
            pg_catalog.convert_to(v_user_id::TEXT || ':' || v_expiry_epoch::TEXT, 'UTF8'),
            v_actor_key,
            'sha256'
        ),
        'hex'
    );
    PERFORM university.set_authenticated_actor(v_user_id, v_expires_at, v_signature);
    v_reservation_id := university.create_reservation(
        v_user_id,
        v_room_id,
        TIMESTAMPTZ '2050-06-01 10:00:00+00',
        TIMESTAMPTZ '2050-06-01 12:00:00+00',
        3
    );

    IF NOT EXISTS (
        SELECT 1 FROM university.reservations
        WHERE reservation_id = v_reservation_id
          AND status = 'PENDING'
          AND attendee_count = 3
    ) THEN
        RAISE EXCEPTION 'Reservation function did not create the expected row';
    END IF;

    PERFORM university.cancel_reservation(v_reservation_id);

    IF NOT EXISTS (
        SELECT 1 FROM university.reservation_history
        WHERE reservation_id = v_reservation_id
          AND old_status = 'PENDING'
          AND new_status = 'CANCELLED'
          AND changed_by = v_user_id
    ) THEN
        RAISE EXCEPTION 'Cancellation did not produce the expected history record';
    END IF;

    DELETE FROM university.reservation_history WHERE reservation_id = v_reservation_id;
    DELETE FROM university.reservations WHERE reservation_id = v_reservation_id;

    BEGIN
        PERFORM university.create_reservation(
            v_user_id,
            (SELECT room_id FROM university.rooms WHERE room_code = 'R101'),
            TIMESTAMPTZ '2051-01-01 10:00:00+00',
            TIMESTAMPTZ '2051-01-01 11:00:00+00',
            999
        );
        RAISE EXCEPTION 'Expected capacity validation to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;
            IF v_message NOT LIKE 'Attendee count % exceeds room capacity %' THEN
                RAISE;
            END IF;
    END;

    SELECT r.start_at, r.end_at
      INTO v_existing_start, v_existing_end
      FROM university.reservations AS r
      JOIN university.rooms AS room ON room.room_id = r.room_id
     WHERE room.room_code = 'R101'
       AND r.status IN ('PENDING', 'CONFIRMED')
     ORDER BY r.start_at
     LIMIT 1;

    v_expires_at := pg_catalog.clock_timestamp() + INTERVAL '2 minutes';
    v_expiry_epoch := EXTRACT(epoch FROM v_expires_at)::BIGINT;
    v_signature := pg_catalog.encode(
        university_crypto.hmac(
            pg_catalog.convert_to(v_other_user_id::TEXT || ':' || v_expiry_epoch::TEXT, 'UTF8'),
            v_actor_key,
            'sha256'
        ),
        'hex'
    );
    PERFORM university.set_authenticated_actor(v_other_user_id, v_expires_at, v_signature);
    BEGIN
        PERFORM university.create_reservation(
            v_other_user_id,
            (SELECT room_id FROM university.rooms WHERE room_code = 'R101'),
            v_existing_start,
            v_existing_end,
            1
        );
        RAISE EXCEPTION 'Expected overlapping reservation validation to fail';
    EXCEPTION
        WHEN exclusion_violation THEN
            GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;
            IF v_message NOT LIKE 'Room % is already reserved%' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        PERFORM university.create_reservation(
            v_user_id,
            v_room_id,
            TIMESTAMPTZ '2052-01-01 10:00:00+00',
            TIMESTAMPTZ '2052-01-01 11:00:00+00',
            1
        );
        RAISE EXCEPTION 'Expected actor mismatch validation to fail';
    EXCEPTION
        WHEN insufficient_privilege THEN
            GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;
            IF v_message NOT LIKE 'Reservation user must match%' THEN
                RAISE;
            END IF;
    END;
END;
$$;

SELECT 'reservation function success and failure tests passed' AS result;
