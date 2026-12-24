CREATE DATABASE IF NOT EXISTS event_ticket_booking
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE event_ticket_booking;

CREATE TABLE IF NOT EXISTS venues (
    venue_id INT AUTO_INCREMENT PRIMARY KEY,
    venue_name VARCHAR(100) NOT NULL,
    address VARCHAR(200) NOT NULL,
    UNIQUE (venue_name, address)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS organizers (
    organizer_id INT AUTO_INCREMENT PRIMARY KEY,
    organizer_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS attendees (
    attendee_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS events (
    event_id INT AUTO_INCREMENT PRIMARY KEY,
    organizer_id INT NOT NULL,
    venue_id INT NOT NULL,
    event_name VARCHAR(120) NOT NULL,
    starts_at DATETIME NOT NULL,
    ends_at DATETIME NOT NULL,
    CONSTRAINT chk_event_time CHECK (ends_at > starts_at),
    CONSTRAINT fk_event_organizer FOREIGN KEY (organizer_id) REFERENCES organizers(organizer_id),
    CONSTRAINT fk_event_venue FOREIGN KEY (venue_id) REFERENCES venues(venue_id),
    INDEX idx_events_start (starts_at)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS ticket_types (
    ticket_type_id INT AUTO_INCREMENT PRIMARY KEY,
    event_id INT NOT NULL,
    type_name VARCHAR(60) NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    capacity INT NOT NULL,
    available INT NOT NULL,
    UNIQUE (event_id, type_name),
    CONSTRAINT fk_type_event FOREIGN KEY (event_id) REFERENCES events(event_id),
    CONSTRAINT chk_price CHECK (unit_price >= 0),
    CONSTRAINT chk_capacity CHECK (capacity > 0 AND available BETWEEN 0 AND capacity)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bookings (
    booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    attendee_id INT NOT NULL,
    ticket_type_id INT NOT NULL,
    quantity INT NOT NULL,
    booked_unit_price DECIMAL(10,2) NOT NULL,
    status ENUM('CONFIRMED','CANCELLED') NOT NULL DEFAULT 'CONFIRMED',
    booked_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    CONSTRAINT chk_booking_quantity CHECK (quantity BETWEEN 1 AND 10),
    CONSTRAINT chk_booked_price CHECK (booked_unit_price >= 0),
    CONSTRAINT fk_booking_attendee FOREIGN KEY (attendee_id) REFERENCES attendees(attendee_id),
    CONSTRAINT fk_booking_type FOREIGN KEY (ticket_type_id) REFERENCES ticket_types(ticket_type_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS booking_audit (
    audit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    booking_id BIGINT NOT NULL,
    old_status ENUM('CONFIRMED','CANCELLED') NOT NULL,
    new_status ENUM('CONFIRMED','CANCELLED') NOT NULL,
    changed_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    CONSTRAINT fk_audit_booking FOREIGN KEY (booking_id) REFERENCES bookings(booking_id)
) ENGINE=InnoDB;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW event_catalog AS
SELECT e.event_id, e.event_name, e.starts_at, v.venue_name,
       t.ticket_type_id, t.type_name, t.unit_price, t.available
FROM events e
JOIN venues v ON v.venue_id = e.venue_id
JOIN ticket_types t ON t.event_id = e.event_id;
