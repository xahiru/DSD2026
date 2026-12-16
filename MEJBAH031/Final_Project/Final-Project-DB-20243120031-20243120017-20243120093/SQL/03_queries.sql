-- ============================================================
-- Hotel Booking and Room Management System
-- File 03: Query design (11 queries)
-- Run this file after 01 and 02.
-- ============================================================

USE hotel_booking_db;

-- ------------------------------------------------------------
-- Q1. Available rooms with type name and price
-- ------------------------------------------------------------
SELECT r.room_number, r.floor, rt.type_name, rt.base_price, rt.max_guests
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE r.status = 'Available'
ORDER BY rt.base_price, r.room_number;

-- ------------------------------------------------------------
-- Q2. Find guests from a name part (case-insensitive search)
-- ------------------------------------------------------------
SELECT guest_id, CONCAT(first_name, ' ', last_name) AS guest_name,
       email, phone, country
FROM guest
WHERE first_name LIKE '%an%' OR last_name LIKE '%an%'
ORDER BY last_name;

-- ------------------------------------------------------------
-- Q3. Current in-house guests (CheckedIn bookings)
-- ------------------------------------------------------------
SELECT b.booking_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
       r.room_number,
       rt.type_name,
       b.check_in_date,
       b.check_out_date
FROM booking b
JOIN guest g      ON g.guest_id = b.guest_id
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status = 'CheckedIn'
ORDER BY r.room_number;

-- ------------------------------------------------------------
-- Q4. Monthly revenue from paid payments
-- ------------------------------------------------------------
SELECT DATE_FORMAT(payment_date, '%Y-%m') AS month,
       COUNT(*)                           AS paid_bookings,
       SUM(amount)                        AS revenue
FROM payment
WHERE payment_status = 'Paid'
GROUP BY DATE_FORMAT(payment_date, '%Y-%m')
ORDER BY month;

-- ------------------------------------------------------------
-- Q5. Bookings per room type, with average amount
-- ------------------------------------------------------------
SELECT rt.type_name,
       COUNT(b.booking_id)        AS total_bookings,
       ROUND(AVG(b.total_amount), 2) AS avg_amount,
       SUM(b.total_amount)        AS total_value
FROM booking b
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status <> 'Cancelled'
GROUP BY rt.type_name
ORDER BY total_bookings DESC;

-- ------------------------------------------------------------
-- Q6. Guests with more than one booking (HAVING)
-- ------------------------------------------------------------
SELECT g.guest_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
       COUNT(b.booking_id) AS booking_count,
       SUM(b.total_amount) AS lifetime_value
FROM guest g
JOIN booking b ON b.guest_id = g.guest_id
WHERE b.status <> 'Cancelled'
GROUP BY g.guest_id, g.first_name, g.last_name
HAVING COUNT(b.booking_id) > 1
ORDER BY booking_count DESC, lifetime_value DESC;

-- ------------------------------------------------------------
-- Q7. Pending payments (money still owed)
-- ------------------------------------------------------------
SELECT p.payment_id,
       p.booking_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
       r.room_number,
       b.check_in_date,
       p.amount,
       p.method
FROM payment p
JOIN booking b ON b.booking_id = p.booking_id
JOIN guest g   ON g.guest_id = b.guest_id
JOIN room r    ON r.room_id = b.room_id
WHERE p.payment_status = 'Pending'
ORDER BY b.check_in_date;

-- ------------------------------------------------------------
-- Q8. Average stay length (in nights) per room type
-- ------------------------------------------------------------
SELECT rt.type_name,
       ROUND(AVG(DATEDIFF(b.check_out_date, b.check_in_date)), 1) AS avg_nights
FROM booking b
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status = 'CheckedOut'
GROUP BY rt.type_name
ORDER BY avg_nights DESC;

-- ------------------------------------------------------------
-- Q9. Rooms that have never been booked
-- ------------------------------------------------------------
SELECT r.room_id, r.room_number, r.floor, rt.type_name, r.status
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE NOT EXISTS (
    SELECT 1 FROM booking b WHERE b.room_id = r.room_id
)
ORDER BY r.room_number;

-- ------------------------------------------------------------
-- Q10. Top 5 guests by total booking value
-- ------------------------------------------------------------
SELECT CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
       g.email,
       COUNT(b.booking_id)  AS bookings,
       SUM(b.total_amount)  AS total_spent
FROM guest g
JOIN booking b ON b.guest_id = g.guest_id
WHERE b.status <> 'Cancelled'
GROUP BY g.guest_id, g.first_name, g.last_name, g.email
ORDER BY total_spent DESC
LIMIT 5;

-- ------------------------------------------------------------
-- Q11. Guests who have booked every budget room type
-- Room types with base_price <= 260 are Standard and Twin.
-- This is a division-style query, written with NOT EXISTS.
-- ------------------------------------------------------------
SELECT g.guest_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
       g.country
FROM guest g
WHERE NOT EXISTS (
    SELECT 1
    FROM room_type rt
    WHERE rt.base_price <= 260
      AND NOT EXISTS (
          SELECT 1
          FROM booking b
          JOIN room r ON r.room_id = b.room_id
          WHERE b.guest_id = g.guest_id
            AND r.room_type_id = rt.room_type_id
            AND b.status <> 'Cancelled'
      )
)
ORDER BY g.guest_id;
