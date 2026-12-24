-- ============================================================
-- UNIVERSITY SMART FACILITY & STUDY ROOM RESERVATION SYSTEM
-- PostgreSQL 17
-- Complete Database Schema
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS university;

SET search_path TO university, public;

-- ============================================================
-- 1. ROLES
-- ============================================================

CREATE TABLE IF NOT EXISTS university.roles (
    role_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT
);

-- ============================================================
-- 2. USERS
-- ============================================================

CREATE TABLE IF NOT EXISTS university.users (
    user_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_id BIGINT NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    student_number VARCHAR(50),
    account_status VARCHAR(30) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_users_roles
        FOREIGN KEY (role_id)
        REFERENCES university.roles(role_id)
);

-- ============================================================
-- 3. BUILDINGS
-- ============================================================

CREATE TABLE IF NOT EXISTS university.buildings (
    building_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    building_name VARCHAR(150) NOT NULL,
    building_code VARCHAR(50) NOT NULL UNIQUE,
    location TEXT,
    description TEXT
);

-- ============================================================
-- 4. FLOORS
-- ============================================================

CREATE TABLE IF NOT EXISTS university.floors (
    floor_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    building_id BIGINT NOT NULL,
    floor_number INTEGER NOT NULL,
    floor_name VARCHAR(100),

    CONSTRAINT fk_floors_buildings
        FOREIGN KEY (building_id)
        REFERENCES university.buildings(building_id),

    CONSTRAINT uq_floor_building_number
        UNIQUE (building_id, floor_number)
);

-- ============================================================
-- 5. ROOMS
-- ============================================================

CREATE TABLE IF NOT EXISTS university.rooms (
    room_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    floor_id BIGINT NOT NULL,
    room_name VARCHAR(150) NOT NULL,
    room_code VARCHAR(50) NOT NULL UNIQUE,
    room_type VARCHAR(50) NOT NULL,
    capacity INTEGER NOT NULL,
    status VARCHAR(30) NOT NULL,
    description TEXT,

    CONSTRAINT fk_rooms_floors
        FOREIGN KEY (floor_id)
        REFERENCES university.floors(floor_id),

    CONSTRAINT chk_room_capacity
        CHECK (capacity > 0)
);

-- ============================================================
-- 6. FACILITIES
-- ============================================================

CREATE TABLE IF NOT EXISTS university.facilities (
    facility_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    facility_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

-- ============================================================
-- 7. ROOM_FACILITIES
-- ============================================================

CREATE TABLE IF NOT EXISTS university.room_facilities (
    room_id BIGINT NOT NULL,
    facility_id BIGINT NOT NULL,
    quantity INTEGER NOT NULL DEFAULT 1,

    PRIMARY KEY (room_id, facility_id),

    CONSTRAINT fk_room_facilities_rooms
        FOREIGN KEY (room_id)
        REFERENCES university.rooms(room_id),

    CONSTRAINT fk_room_facilities_facilities
        FOREIGN KEY (facility_id)
        REFERENCES university.facilities(facility_id),

    CONSTRAINT chk_facility_quantity
        CHECK (quantity >= 0)
);

-- ============================================================
-- 8. RESERVATIONS
-- ============================================================

CREATE TABLE IF NOT EXISTS university.reservations (
    reservation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT NOT NULL,
    room_id BIGINT NOT NULL,
    start_at TIMESTAMPTZ NOT NULL,
    end_at TIMESTAMPTZ NOT NULL,
    attendee_count INTEGER NOT NULL,
    status VARCHAR(30) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_reservations_users
        FOREIGN KEY (user_id)
        REFERENCES university.users(user_id),

    CONSTRAINT fk_reservations_rooms
        FOREIGN KEY (room_id)
        REFERENCES university.rooms(room_id),

    CONSTRAINT chk_reservation_time
        CHECK (end_at > start_at),

    CONSTRAINT chk_attendee_count
        CHECK (attendee_count > 0)
);

-- ============================================================
-- 9. RESERVATION_HISTORY
-- ============================================================

CREATE TABLE IF NOT EXISTS university.reservation_history (
    history_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id BIGINT NOT NULL,
    old_status VARCHAR(30),
    new_status VARCHAR(30) NOT NULL,
    changed_by BIGINT NOT NULL,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_history_reservations
        FOREIGN KEY (reservation_id)
        REFERENCES university.reservations(reservation_id),

    CONSTRAINT fk_history_users
        FOREIGN KEY (changed_by)
        REFERENCES university.users(user_id)
);

-- ============================================================
-- 10. MAINTENANCE_REQUESTS
-- ============================================================

CREATE TABLE IF NOT EXISTS university.maintenance_requests (
    request_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_id BIGINT NOT NULL,
    reported_by BIGINT NOT NULL,
    assigned_to BIGINT,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    priority VARCHAR(30) NOT NULL,
    status VARCHAR(30) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_maintenance_rooms
        FOREIGN KEY (room_id)
        REFERENCES university.rooms(room_id),

    CONSTRAINT fk_maintenance_reported_by
        FOREIGN KEY (reported_by)
        REFERENCES university.users(user_id),

    CONSTRAINT fk_maintenance_assigned_to
        FOREIGN KEY (assigned_to)
        REFERENCES university.users(user_id)
);

-- ============================================================
-- 11. MAINTENANCE_LOGS
-- ============================================================

CREATE TABLE IF NOT EXISTS university.maintenance_logs (
    log_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id BIGINT NOT NULL,
    technician_id BIGINT NOT NULL,
    action_description TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_logs_requests
        FOREIGN KEY (request_id)
        REFERENCES university.maintenance_requests(request_id),

    CONSTRAINT fk_logs_technicians
        FOREIGN KEY (technician_id)
        REFERENCES university.users(user_id)
);

-- ============================================================
-- 12. NOTIFICATIONS
-- ============================================================

CREATE TABLE IF NOT EXISTS university.notifications (
    notification_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_notifications_users
        FOREIGN KEY (user_id)
        REFERENCES university.users(user_id)
);

-- ============================================================
-- INDEXES
-- ============================================================

CREATE INDEX IF NOT EXISTS idx_users_role_id
    ON university.users(role_id);

CREATE INDEX IF NOT EXISTS idx_floors_building_id
    ON university.floors(building_id);

CREATE INDEX IF NOT EXISTS idx_rooms_floor_id
    ON university.rooms(floor_id);

CREATE INDEX IF NOT EXISTS idx_rooms_status
    ON university.rooms(status);

CREATE INDEX IF NOT EXISTS idx_room_facilities_facility_id
    ON university.room_facilities(facility_id);

CREATE INDEX IF NOT EXISTS idx_reservations_user_id
    ON university.reservations(user_id);

CREATE INDEX IF NOT EXISTS idx_reservations_room_id
    ON university.reservations(room_id);

CREATE INDEX IF NOT EXISTS idx_reservations_start_at
    ON university.reservations(start_at);

CREATE INDEX IF NOT EXISTS idx_reservations_status
    ON university.reservations(status);

CREATE INDEX IF NOT EXISTS idx_history_reservation_id
    ON university.reservation_history(reservation_id);

CREATE INDEX IF NOT EXISTS idx_maintenance_room_id
    ON university.maintenance_requests(room_id);

CREATE INDEX IF NOT EXISTS idx_maintenance_reported_by
    ON university.maintenance_requests(reported_by);

CREATE INDEX IF NOT EXISTS idx_maintenance_assigned_to
    ON university.maintenance_requests(assigned_to);

CREATE INDEX IF NOT EXISTS idx_logs_request_id
    ON university.maintenance_logs(request_id);

CREATE INDEX IF NOT EXISTS idx_notifications_user_id
    ON university.notifications(user_id);

CREATE INDEX IF NOT EXISTS idx_notifications_unread
    ON university.notifications(user_id, is_read);

-- ============================================================
-- RESERVATION HISTORY TRIGGER
-- Automatically records reservation status changes.
-- ============================================================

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

        -- The signed actor is validated by current_actor_id(); do not attribute
        -- an administrative change to the reservation owner as a fallback.
        actor_id := university.current_actor_id();

        IF actor_id IS NULL THEN
            RAISE EXCEPTION 'Authenticated actor context is required for reservation status changes'
                USING ERRCODE = '42501';
        END IF;

        INSERT INTO university.reservation_history (
            reservation_id,
            old_status,
            new_status,
            changed_by
        )
        VALUES (
            NEW.reservation_id,
            OLD.status,
            NEW.status,
            actor_id
        );
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_reservation_status_history
ON university.reservations;

CREATE TRIGGER trg_reservation_status_history
AFTER UPDATE OF status
ON university.reservations
FOR EACH ROW
EXECUTE FUNCTION university.log_reservation_status_change();

COMMIT;

-- ============================================================
-- END OF DATABASE SCHEMA
-- ============================================================
