"""The 11 project queries, shown and runnable in the SQL Workbench."""

QUERY_PRESETS = [
    {
        "id": "q1",
        "title": "Available rooms",
        "tag": "JOIN + filter",
        "description": "Room types and prices for every room that is open right now.",
        "sql": """SELECT r.room_number, r.floor, rt.type_name, rt.base_price, rt.max_guests
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE r.status = 'Available'
ORDER BY rt.base_price, r.room_number""",
    },
    {
        "id": "q2",
        "title": "Guest name search",
        "tag": "LIKE search",
        "description": "Case-insensitive search for guests whose name contains \"an\".",
        "sql": """SELECT guest_id, CONCAT(first_name, ' ', last_name) AS guest_name,
       email, phone, country
FROM guest
WHERE first_name LIKE '%an%' OR last_name LIKE '%an%'
ORDER BY last_name""",
    },
    {
        "id": "q3",
        "title": "In-house guests",
        "tag": "4-table JOIN",
        "description": "Every guest who is checked in now, with room and stay dates.",
        "sql": """SELECT b.booking_id,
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
ORDER BY r.room_number""",
    },
    {
        "id": "q4",
        "title": "Monthly revenue",
        "tag": "GROUP BY",
        "description": "Paid bookings and money received for each month.",
        "sql": """SELECT DATE_FORMAT(payment_date, '%Y-%m') AS month,
       COUNT(*)                           AS paid_bookings,
       SUM(amount)                        AS revenue
FROM payment
WHERE payment_status = 'Paid'
GROUP BY DATE_FORMAT(payment_date, '%Y-%m')
ORDER BY month""",
    },
    {
        "id": "q5",
        "title": "Room type performance",
        "tag": "GROUP BY + AVG",
        "description": "Bookings, average value and total value for each room type.",
        "sql": """SELECT rt.type_name,
       COUNT(b.booking_id)           AS total_bookings,
       ROUND(AVG(b.total_amount), 2) AS avg_amount,
       SUM(b.total_amount)           AS total_value
FROM booking b
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status <> 'Cancelled'
GROUP BY rt.type_name
ORDER BY total_bookings DESC""",
    },
    {
        "id": "q6",
        "title": "Repeat guests",
        "tag": "HAVING",
        "description": "Guests with more than one active booking, by booking count.",
        "sql": """SELECT g.guest_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
       COUNT(b.booking_id) AS booking_count,
       SUM(b.total_amount) AS lifetime_value
FROM guest g
JOIN booking b ON b.guest_id = g.guest_id
WHERE b.status <> 'Cancelled'
GROUP BY g.guest_id, g.first_name, g.last_name
HAVING COUNT(b.booking_id) > 1
ORDER BY booking_count DESC, lifetime_value DESC""",
    },
    {
        "id": "q7",
        "title": "Pending payments",
        "tag": "Multi-table JOIN",
        "description": "Money still owed, sorted by the arrival date.",
        "sql": """SELECT p.payment_id,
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
ORDER BY b.check_in_date""",
    },
    {
        "id": "q8",
        "title": "Average stay per room type",
        "tag": "DATEDIFF + AVG",
        "description": "Average nights stayed for completed bookings.",
        "sql": """SELECT rt.type_name,
       ROUND(AVG(DATEDIFF(b.check_out_date, b.check_in_date)), 1) AS avg_nights
FROM booking b
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status = 'CheckedOut'
GROUP BY rt.type_name
ORDER BY avg_nights DESC""",
    },
    {
        "id": "q9",
        "title": "Rooms never booked",
        "tag": "NOT EXISTS",
        "description": "Rooms that have no booking at all.",
        "sql": """SELECT r.room_id, r.room_number, r.floor, rt.type_name, r.status
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE NOT EXISTS (
    SELECT 1 FROM booking b WHERE b.room_id = r.room_id
)
ORDER BY r.room_number""",
    },
    {
        "id": "q10",
        "title": "Top 5 guests by value",
        "tag": "ORDER BY + LIMIT",
        "description": "The five guests with the highest total booking value.",
        "sql": """SELECT CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
       g.email,
       COUNT(b.booking_id)  AS bookings,
       SUM(b.total_amount)  AS total_spent
FROM guest g
JOIN booking b ON b.guest_id = g.guest_id
WHERE b.status <> 'Cancelled'
GROUP BY g.guest_id, g.first_name, g.last_name, g.email
ORDER BY total_spent DESC
LIMIT 5""",
    },
    {
        "id": "q11",
        "title": "Loyal budget guests",
        "tag": "Division · NOT EXISTS",
        "description": "Guests who booked every budget room type (Standard and Twin).",
        "sql": """SELECT g.guest_id,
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
ORDER BY g.guest_id""",
    },
]
