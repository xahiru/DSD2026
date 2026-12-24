-- Transaction 1: the function checks actor, user status, room status,
-- interval, capacity, and current availability. The exclusion constraint
-- remains the final concurrency-safe guard. The SQL below is an owner-run
-- demonstration that signs a test token; a real service signs after auth.
BEGIN;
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

SELECT university.create_reservation(
    (SELECT user_id FROM university.users WHERE email = 'student001@university.edu'),
    (SELECT room_id FROM university.rooms WHERE room_code = 'R102'),
    TIMESTAMPTZ '2099-12-10 10:00:00+00',
    TIMESTAMPTZ '2099-12-10 12:00:00+00',
    3
) AS reservation_id;
COMMIT;

-- If any statement fails, issue ROLLBACK instead of COMMIT. PostgreSQL marks
-- the failed transaction aborted; no partial reservation is committed.
-- A status-history row is written only on a later status change, since the
-- initial status has no old_status value.
