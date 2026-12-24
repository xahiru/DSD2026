

CREATE OR REPLACE FUNCTION university.log_reservation_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, university
AS $$
DECLARE
    actor_id BIGINT;
BEGIN
    IF NEW.status IS DISTINCT FROM OLD.status THEN
        actor_id := university.current_actor_id();

        IF actor_id IS NULL THEN
            RAISE EXCEPTION 'Authenticated actor context is required for reservation status changes'
                USING ERRCODE = '42501';
        END IF;

        INSERT INTO university.reservation_history (
            reservation_id, old_status, new_status, changed_by
        )
        VALUES (
            NEW.reservation_id, OLD.status, NEW.status, actor_id
        );
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION university.enforce_reservation_capacity()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, university
AS $$
DECLARE
    room_capacity INTEGER;
BEGIN
    SELECT r.capacity
      INTO room_capacity
      FROM university.rooms AS r
     WHERE r.room_id = NEW.room_id
       FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Room % does not exist', NEW.room_id
            USING ERRCODE = '23503';
    END IF;

    IF NEW.attendee_count > room_capacity THEN
        RAISE EXCEPTION 'Attendee count % exceeds room capacity %',
            NEW.attendee_count, room_capacity
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION university.prevent_room_capacity_below_reservations()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, university
AS $$
BEGIN
    IF NEW.capacity < OLD.capacity AND EXISTS (
        SELECT 1
          FROM university.reservations AS r
         WHERE r.room_id = NEW.room_id
           AND r.status IN ('PENDING', 'CONFIRMED')
           AND r.attendee_count > NEW.capacity
    ) THEN
        RAISE EXCEPTION 'Room capacity cannot be reduced below an active reservation attendee count'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_reservation_status_history
    ON university.reservations;
CREATE TRIGGER trg_reservation_status_history
AFTER UPDATE OF status ON university.reservations
FOR EACH ROW
EXECUTE FUNCTION university.log_reservation_status_change();

DROP TRIGGER IF EXISTS trg_reservation_capacity
    ON university.reservations;
CREATE TRIGGER trg_reservation_capacity
BEFORE INSERT OR UPDATE OF room_id, attendee_count, status
ON university.reservations
FOR EACH ROW
EXECUTE FUNCTION university.enforce_reservation_capacity();

DROP TRIGGER IF EXISTS trg_room_capacity_change
    ON university.rooms;
CREATE TRIGGER trg_room_capacity_change
BEFORE UPDATE OF capacity ON university.rooms
FOR EACH ROW
EXECUTE FUNCTION university.prevent_room_capacity_below_reservations();
