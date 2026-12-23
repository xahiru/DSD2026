-- The trusted service signs "user_id:expiry_epoch" with a key stored only in
-- university_security. GUC values alone are never trusted.
CREATE OR REPLACE FUNCTION university.current_actor_id()
RETURNS BIGINT
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
SET search_path = pg_catalog, university, university_security
AS $$
DECLARE
    actor_text TEXT;
    expiry_text TEXT;
    signature_text TEXT;
    actor_id BIGINT;
    expiry_epoch BIGINT;
    actor_key BYTEA;
    expected_signature BYTEA;
    supplied_signature BYTEA;
BEGIN
    actor_text := NULLIF(pg_catalog.current_setting('app.actor_user_id', TRUE), '');
    expiry_text := NULLIF(pg_catalog.current_setting('app.actor_expiry', TRUE), '');
    signature_text := NULLIF(pg_catalog.current_setting('app.actor_signature', TRUE), '');

    IF actor_text IS NULL AND expiry_text IS NULL AND signature_text IS NULL THEN
        RETURN NULL;
    END IF;

    IF actor_text IS NULL OR expiry_text IS NULL OR signature_text IS NULL THEN
        RAISE EXCEPTION 'Authenticated actor context is incomplete'
            USING ERRCODE = '42501';
    END IF;

    BEGIN
        actor_id := actor_text::BIGINT;
        expiry_epoch := expiry_text::BIGINT;
        supplied_signature := pg_catalog.decode(signature_text, 'hex');
    EXCEPTION
        WHEN invalid_text_representation OR invalid_parameter_value THEN
            RAISE EXCEPTION 'Authenticated actor context is invalid'
                USING ERRCODE = '42501';
    END;

    IF expiry_epoch <= EXTRACT(epoch FROM pg_catalog.clock_timestamp())::BIGINT
       OR expiry_epoch >
          EXTRACT(epoch FROM pg_catalog.clock_timestamp() + INTERVAL '5 minutes')::BIGINT THEN
        RAISE EXCEPTION 'Authenticated actor context has expired or exceeds its lifetime'
            USING ERRCODE = '42501';
    END IF;

    SELECT key_material
      INTO actor_key
      FROM university_security.actor_signing_keys
     WHERE key_name = 'actor-context';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Actor-signing key is not provisioned'
            USING ERRCODE = '55000';
    END IF;

    expected_signature := university_crypto.hmac(
        pg_catalog.convert_to(actor_id::TEXT || ':' || expiry_epoch::TEXT, 'UTF8'),
        actor_key,
        'sha256'
    );

    IF supplied_signature IS DISTINCT FROM expected_signature
       OR NOT EXISTS (
           SELECT 1
           FROM university.users AS u
           WHERE u.user_id = actor_id
             AND u.account_status = 'ACTIVE'
       ) THEN
        RAISE EXCEPTION 'Authenticated actor signature or account is invalid'
            USING ERRCODE = '42501';
    END IF;

    RETURN actor_id;
END;
$$;

CREATE OR REPLACE FUNCTION university.set_authenticated_actor(
    p_user_id BIGINT,
    p_expires_at TIMESTAMPTZ,
    p_signature TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, university, university_security
AS $$
DECLARE
    expiry_epoch BIGINT;
    actor_key BYTEA;
    supplied_signature BYTEA;
    expected_signature BYTEA;
BEGIN
    IF p_user_id IS NULL OR p_expires_at IS NULL OR p_signature IS NULL THEN
        RAISE EXCEPTION 'Authenticated actor token values cannot be null'
            USING ERRCODE = '42501';
    END IF;

    expiry_epoch := EXTRACT(epoch FROM p_expires_at)::BIGINT;
    IF expiry_epoch <= EXTRACT(epoch FROM pg_catalog.clock_timestamp())::BIGINT
       OR expiry_epoch >
          EXTRACT(epoch FROM pg_catalog.clock_timestamp() + INTERVAL '5 minutes')::BIGINT THEN
        RAISE EXCEPTION 'Authenticated actor token has expired or exceeds its lifetime'
            USING ERRCODE = '42501';
    END IF;

    SELECT key_material
      INTO actor_key
      FROM university_security.actor_signing_keys
     WHERE key_name = 'actor-context';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Actor-signing key is not provisioned'
            USING ERRCODE = '55000';
    END IF;

    BEGIN
        supplied_signature := pg_catalog.decode(p_signature, 'hex');
    EXCEPTION
        WHEN invalid_text_representation OR invalid_parameter_value THEN
            RAISE EXCEPTION 'Authenticated actor signature is invalid'
                USING ERRCODE = '42501';
    END;

    expected_signature := university_crypto.hmac(
        pg_catalog.convert_to(p_user_id::TEXT || ':' || expiry_epoch::TEXT, 'UTF8'),
        actor_key,
        'sha256'
    );

    IF supplied_signature IS DISTINCT FROM expected_signature
       OR NOT EXISTS (
           SELECT 1
           FROM university.users AS u
           WHERE u.user_id = p_user_id
             AND u.account_status = 'ACTIVE'
       ) THEN
        RAISE EXCEPTION 'Authenticated actor signature or account is invalid'
            USING ERRCODE = '42501';
    END IF;

    PERFORM pg_catalog.set_config('app.actor_user_id', p_user_id::TEXT, TRUE);
    PERFORM pg_catalog.set_config('app.actor_expiry', expiry_epoch::TEXT, TRUE);
    PERFORM pg_catalog.set_config('app.actor_signature', p_signature, TRUE);
END;
$$;

CREATE OR REPLACE FUNCTION university.create_reservation(
    p_user_id BIGINT,
    p_room_id BIGINT,
    p_start_at TIMESTAMPTZ,
    p_end_at TIMESTAMPTZ,
    p_attendee_count INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, university
AS $$
DECLARE
    v_user_status VARCHAR(30);
    v_room_status VARCHAR(30);
    v_capacity INTEGER;
    v_reservation_id BIGINT;
BEGIN
    IF p_user_id IS NULL OR p_room_id IS NULL
       OR p_start_at IS NULL OR p_end_at IS NULL
       OR p_attendee_count IS NULL THEN
        RAISE EXCEPTION 'Reservation arguments cannot be null'
            USING ERRCODE = '22004';
    END IF;

    IF p_user_id IS DISTINCT FROM university.current_actor_id() THEN
        RAISE EXCEPTION 'Reservation user must match the authenticated transaction actor'
            USING ERRCODE = '42501';
    END IF;

    IF p_end_at <= p_start_at THEN
        RAISE EXCEPTION 'Reservation end time must be after its start time'
            USING ERRCODE = '23514';
    END IF;

    IF p_attendee_count <= 0 THEN
        RAISE EXCEPTION 'Attendee count must be positive'
            USING ERRCODE = '23514';
    END IF;

    SELECT u.account_status
      INTO v_user_status
      FROM university.users AS u
     WHERE u.user_id = p_user_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User % does not exist', p_user_id
            USING ERRCODE = '23503';
    END IF;

    IF v_user_status <> 'ACTIVE' THEN
        RAISE EXCEPTION 'User % is not active', p_user_id
            USING ERRCODE = '23514';
    END IF;

    -- This row lock serializes capacity checks with room-capacity changes.
    SELECT r.capacity, r.status
      INTO v_capacity, v_room_status
      FROM university.rooms AS r
     WHERE r.room_id = p_room_id
       FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Room % does not exist', p_room_id
            USING ERRCODE = '23503';
    END IF;

    IF v_room_status <> 'AVAILABLE' THEN
        RAISE EXCEPTION 'Room % is not available for reservation', p_room_id
            USING ERRCODE = '23514';
    END IF;

    IF p_attendee_count > v_capacity THEN
        RAISE EXCEPTION 'Attendee count % exceeds room capacity %',
            p_attendee_count, v_capacity
            USING ERRCODE = '23514';
    END IF;

    IF EXISTS (
        SELECT 1
          FROM university.reservations AS r
         WHERE r.room_id = p_room_id
           AND r.status IN ('PENDING', 'CONFIRMED')
           AND tstzrange(r.start_at, r.end_at, '[)')
               && tstzrange(p_start_at, p_end_at, '[)')
    ) THEN
        RAISE EXCEPTION 'Room % is already reserved for the requested interval', p_room_id
            USING ERRCODE = '23P01';
    END IF;

    BEGIN
        INSERT INTO university.reservations (
            user_id, room_id, start_at, end_at, attendee_count, status
        )
        VALUES (
            p_user_id, p_room_id, p_start_at, p_end_at, p_attendee_count, 'PENDING'
        )
        RETURNING reservation_id INTO v_reservation_id;
    EXCEPTION
        WHEN exclusion_violation THEN
            RAISE EXCEPTION 'Room % was reserved concurrently for the requested interval', p_room_id
                USING ERRCODE = '23P01';
    END;

    RETURN v_reservation_id;
END;
$$;

CREATE OR REPLACE FUNCTION university.cancel_reservation(p_reservation_id BIGINT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, university
AS $$
BEGIN
    IF university.current_actor_id() IS NULL THEN
        RAISE EXCEPTION 'Authenticated transaction actor is required'
            USING ERRCODE = '42501';
    END IF;

    UPDATE university.reservations
       SET status = 'CANCELLED'
     WHERE reservation_id = p_reservation_id
       AND user_id = university.current_actor_id()
       AND status IN ('PENDING', 'CONFIRMED');

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Reservation is unavailable for cancellation'
            USING ERRCODE = '42501';
    END IF;
END;
$$;

REVOKE ALL ON FUNCTION university.create_reservation(BIGINT, BIGINT, TIMESTAMPTZ, TIMESTAMPTZ, INTEGER)
    FROM PUBLIC;
REVOKE ALL ON FUNCTION university.cancel_reservation(BIGINT)
    FROM PUBLIC;
REVOKE ALL ON FUNCTION university.current_actor_id()
    FROM PUBLIC;
REVOKE ALL ON FUNCTION university.set_authenticated_actor(BIGINT, TIMESTAMPTZ, TEXT)
    FROM PUBLIC;
