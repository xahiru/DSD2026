

BEGIN;

CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA university;
SET LOCAL search_path TO university, pg_catalog;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'university.rooms'::regclass
          AND conname = 'chk_rooms_status'
    ) THEN
        ALTER TABLE university.rooms
            ADD CONSTRAINT chk_rooms_status
            CHECK (status IN ('AVAILABLE', 'UNAVAILABLE', 'MAINTENANCE'));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'university.users'::regclass
          AND conname = 'chk_users_account_status'
    ) THEN
        ALTER TABLE university.users
            ADD CONSTRAINT chk_users_account_status
            CHECK (account_status IN ('ACTIVE', 'INACTIVE', 'SUSPENDED'));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'university.reservations'::regclass
          AND conname = 'chk_reservations_status'
    ) THEN
        ALTER TABLE university.reservations
            ADD CONSTRAINT chk_reservations_status
            CHECK (status IN ('PENDING', 'CONFIRMED', 'CANCELLED', 'REJECTED', 'COMPLETED'));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'university.maintenance_requests'::regclass
          AND conname = 'chk_maintenance_status'
    ) THEN
        ALTER TABLE university.maintenance_requests
            ADD CONSTRAINT chk_maintenance_status
            CHECK (status IN ('OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED', 'CANCELLED'));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'university.maintenance_requests'::regclass
          AND conname = 'chk_maintenance_priority'
    ) THEN
        ALTER TABLE university.maintenance_requests
            ADD CONSTRAINT chk_maintenance_priority
            CHECK (priority IN ('LOW', 'MEDIUM', 'HIGH', 'URGENT'));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'university.reservations'::regclass
          AND conname = 'reservations_no_active_room_overlap'
    ) THEN
        ALTER TABLE university.reservations
            ADD CONSTRAINT reservations_no_active_room_overlap
            EXCLUDE USING gist (
                room_id WITH =,
                tstzrange(start_at, end_at, '[)') WITH &&
            )
            WHERE (status IN ('PENDING', 'CONFIRMED'));
    END IF;
END;
$$;

-- Replace the original non-negative check with the meaningful positive quantity rule.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'university.room_facilities'::regclass
          AND conname = 'chk_facility_quantity'
          AND pg_get_constraintdef(oid) LIKE '%quantity > 0%'
    ) THEN
        ALTER TABLE university.room_facilities
            DROP CONSTRAINT IF EXISTS chk_facility_quantity;
        ALTER TABLE university.room_facilities
            ADD CONSTRAINT chk_facility_quantity CHECK (quantity > 0);
    END IF;
END;
$$;

COMMIT;
