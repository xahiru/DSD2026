-- ============================================================
-- Hotel Booking and Room Management System
-- File 01: Database and table creation (DDL)
-- DBMS: MySQL 8.0+ (tested on MySQL 9.6)
-- ============================================================

DROP DATABASE IF EXISTS hotel_booking_db;
CREATE DATABASE hotel_booking_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE hotel_booking_db;

-- ------------------------------------------------------------
-- Table 1: room_type
-- Stores the room categories and their fixed price per night.
-- ------------------------------------------------------------
CREATE TABLE room_type (
    room_type_id   INT            NOT NULL AUTO_INCREMENT,
    type_name      VARCHAR(30)    NOT NULL,
    base_price     DECIMAL(10,2)  NOT NULL,
    max_guests     TINYINT        NOT NULL DEFAULT 2,
    description    VARCHAR(150)   NULL,
    PRIMARY KEY (room_type_id),
    UNIQUE KEY uq_room_type_name (type_name),
    CONSTRAINT chk_room_type_price  CHECK (base_price > 0),
    CONSTRAINT chk_room_type_guests CHECK (max_guests BETWEEN 1 AND 6)
) ENGINE = InnoDB;

-- ------------------------------------------------------------
-- Table 2: room
-- One row for each physical room in the hotel.
-- status shows the current state of the room.
-- ------------------------------------------------------------
CREATE TABLE room (
    room_id        INT            NOT NULL AUTO_INCREMENT,
    room_number    VARCHAR(10)    NOT NULL,
    room_type_id   INT            NOT NULL,
    floor          TINYINT        NOT NULL,
    status         ENUM('Available','Occupied','Maintenance')
                                  NOT NULL DEFAULT 'Available',
    PRIMARY KEY (room_id),
    UNIQUE KEY uq_room_number (room_number),
    KEY idx_room_type (room_type_id),
    KEY idx_room_status (status),
    CONSTRAINT fk_room_type_info FOREIGN KEY (room_type_id)
        REFERENCES room_type (room_type_id),
    CONSTRAINT chk_room_floor CHECK (floor BETWEEN 1 AND 20)
) ENGINE = InnoDB;

-- ------------------------------------------------------------
-- Table 3: guest
-- Guest contact details. Email is used as the natural key.
-- ------------------------------------------------------------
CREATE TABLE guest (
    guest_id       INT            NOT NULL AUTO_INCREMENT,
    first_name     VARCHAR(40)    NOT NULL,
    last_name      VARCHAR(40)    NOT NULL,
    email          VARCHAR(100)   NOT NULL,
    phone          VARCHAR(20)    NULL,
    country        VARCHAR(40)    NOT NULL DEFAULT 'China',
    created_at     DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (guest_id),
    UNIQUE KEY uq_guest_email (email),
    KEY idx_guest_name (last_name, first_name)
) ENGINE = InnoDB;

-- ------------------------------------------------------------
-- Table 4: staff
-- Hotel employees who create bookings and manage the system.
-- Passwords are stored as a hash, never as plain text.
-- ------------------------------------------------------------
CREATE TABLE staff (
    staff_id       INT            NOT NULL AUTO_INCREMENT,
    full_name      VARCHAR(80)    NOT NULL,
    email          VARCHAR(100)   NOT NULL,
    phone          VARCHAR(20)    NULL,
    role           ENUM('Manager','Receptionist')
                                  NOT NULL DEFAULT 'Receptionist',
    username       VARCHAR(30)    NOT NULL,
    password_hash  VARCHAR(255)   NOT NULL,
    PRIMARY KEY (staff_id),
    UNIQUE KEY uq_staff_email (email),
    UNIQUE KEY uq_staff_username (username)
) ENGINE = InnoDB;

-- ------------------------------------------------------------
-- Table 5: booking
-- A reservation of one room by one guest for a date range.
-- total_amount is calculated by the booking procedure.
-- ------------------------------------------------------------
CREATE TABLE booking (
    booking_id     INT            NOT NULL AUTO_INCREMENT,
    guest_id       INT            NOT NULL,
    room_id        INT            NOT NULL,
    staff_id       INT            NOT NULL,
    check_in_date  DATE           NOT NULL,
    check_out_date DATE           NOT NULL,
    status         ENUM('Booked','CheckedIn','CheckedOut','Cancelled')
                                  NOT NULL DEFAULT 'Booked',
    total_amount   DECIMAL(10,2)  NOT NULL DEFAULT 0.00,
    created_at     DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (booking_id),
    KEY idx_booking_guest (guest_id),
    KEY idx_booking_room (room_id),
    KEY idx_booking_room_dates (room_id, check_in_date, check_out_date),
    KEY idx_booking_dates (check_in_date, check_out_date),
    KEY idx_booking_status (status),
    CONSTRAINT fk_booking_guest FOREIGN KEY (guest_id)
        REFERENCES guest (guest_id),
    CONSTRAINT fk_booking_room FOREIGN KEY (room_id)
        REFERENCES room (room_id),
    CONSTRAINT fk_booking_staff FOREIGN KEY (staff_id)
        REFERENCES staff (staff_id),
    CONSTRAINT chk_booking_dates  CHECK (check_out_date > check_in_date),
    CONSTRAINT chk_booking_amount CHECK (total_amount >= 0)
) ENGINE = InnoDB;

-- ------------------------------------------------------------
-- Table 6: payment
-- One payment record for each booking (1:1 relationship).
-- ------------------------------------------------------------
CREATE TABLE payment (
    payment_id     INT            NOT NULL AUTO_INCREMENT,
    booking_id     INT            NOT NULL,
    amount         DECIMAL(10,2)  NOT NULL,
    method         ENUM('Cash','Card','Online')
                                  NOT NULL DEFAULT 'Cash',
    payment_status ENUM('Paid','Pending','Refunded')
                                  NOT NULL DEFAULT 'Pending',
    payment_date   DATETIME       NULL,
    PRIMARY KEY (payment_id),
    UNIQUE KEY uq_payment_booking (booking_id),
    CONSTRAINT fk_payment_booking FOREIGN KEY (booking_id)
        REFERENCES booking (booking_id) ON DELETE CASCADE,
    CONSTRAINT chk_payment_amount CHECK (amount >= 0)
) ENGINE = InnoDB;

-- Quick check after creation
SHOW TABLES;
