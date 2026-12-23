-- The entire trigger test is rolled back; no sample rows are changed permanently.
BEGIN;

DO $$
DECLARE
    v_reservation_id BIGINT;
    v_inserted_reservation_id BIGINT;
    v_user_id BIGINT;
    v_room_id BIGINT;
    v_before_count BIGINT;
    v_after_status_count BIGINT;
    v_after_unrelated_count BIGINT;
    v_after_same_status_count BIGINT;
    v_actor_key BYTEA;
    v_expires_at TIMESTAMPTZ;
    v_expiry_epoch BIGINT;
    v_signature TEXT;
BEGIN
    SELECT reservation_id, user_id
      INTO v_reservation_id, v_user_id
      FROM university.reservations
     WHERE status = 'PENDING'
     ORDER BY start_at, reservation_id
     LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Trigger test requires a pending seeded reservation';
    END IF;

    SELECT key_material INTO v_actor_key
    FROM university_security.actor_signing_keys
    WHERE key_name = 'actor-context';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Trigger test requires the actor-signing key';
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

    SELECT room_id
      INTO v_room_id
      FROM university.rooms
     WHERE room_code = 'R102';

    INSERT INTO university.reservations (
        user_id, room_id, start_at, end_at, attendee_count, status
    )
    VALUES (
        v_user_id, v_room_id,
        TIMESTAMPTZ '2097-06-01 10:00:00+00',
        TIMESTAMPTZ '2097-06-01 11:00:00+00',
        1, 'PENDING'
    )
    RETURNING reservation_id INTO v_inserted_reservation_id;

    IF EXISTS (
        SELECT 1
        FROM university.reservation_history
        WHERE reservation_id = v_inserted_reservation_id
    ) THEN
        RAISE EXCEPTION 'Reservation INSERT unexpectedly created status history';
    END IF;

    SELECT COUNT(*) INTO v_before_count
    FROM university.reservation_history
    WHERE reservation_id = v_reservation_id;

    UPDATE university.reservations
       SET status = 'CANCELLED'
     WHERE reservation_id = v_reservation_id;

    SELECT COUNT(*) INTO v_after_status_count
    FROM university.reservation_history
    WHERE reservation_id = v_reservation_id;

    IF v_after_status_count <> v_before_count + 1 OR NOT EXISTS (
        SELECT 1
        FROM university.reservation_history
        WHERE reservation_id = v_reservation_id
          AND old_status = 'PENDING'
          AND new_status = 'CANCELLED'
          AND changed_by = v_user_id
    ) THEN
        RAISE EXCEPTION 'Status update did not create the expected history record';
    END IF;

    UPDATE university.reservations
       SET attendee_count = attendee_count
     WHERE reservation_id = v_reservation_id;

    SELECT COUNT(*) INTO v_after_unrelated_count
    FROM university.reservation_history
    WHERE reservation_id = v_reservation_id;

    UPDATE university.reservations
       SET status = status
     WHERE reservation_id = v_reservation_id;

    SELECT COUNT(*) INTO v_after_same_status_count
    FROM university.reservation_history
    WHERE reservation_id = v_reservation_id;

    IF v_after_unrelated_count <> v_after_status_count
       OR v_after_same_status_count <> v_after_status_count THEN
        RAISE EXCEPTION 'Unrelated or unchanged status update created unnecessary history';
    END IF;
END;
$$;

ROLLBACK;
SELECT 'reservation history trigger tests passed; test transaction rolled back' AS result;
