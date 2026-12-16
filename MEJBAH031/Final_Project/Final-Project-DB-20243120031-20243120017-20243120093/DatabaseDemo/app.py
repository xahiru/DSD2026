"""Aurelia Hotel - demo application for the Hotel Booking database.

Run with:  python run_demo.py   (from the DatabaseDemo folder)
"""

from __future__ import annotations

import json
import re
from datetime import date, datetime, timedelta
from decimal import Decimal
from pathlib import Path

import pymysql
from flask import Flask, g, jsonify, render_template, request
from pymysql.cursors import DictCursor

import db
from queries import QUERY_PRESETS

BASE_DIR = Path(__file__).resolve().parent
app = Flask(__name__)
app.json.sort_keys = False

ROOM_IMAGES = {
    "Standard": "room_standard.jpg",
    "Twin": "room_twin.jpg",
    "Deluxe": "room_deluxe.jpg",
    "Family": "room_family.jpg",
    "Suite": "room_suite.jpg",
}

VALID_METHODS = ("Cash", "Card", "Online")

PRETTY_LABELS = {
    "CheckedIn": "Checked in",
    "CheckedOut": "Checked out",
    "Booked": "Booked",
    "Cancelled": "Cancelled",
    "Paid": "Paid",
    "Pending": "Pending",
    "Refunded": "Refunded",
    "Available": "Available",
    "Occupied": "Occupied",
    "Maintenance": "Maintenance",
}

SCHEMA_TABLES = [
    {
        "name": "room_type",
        "label": "Room types",
        "icon": "i-tag",
        "tone": "amber",
        "note": "5 categories with fixed nightly price",
        "columns": [
            ("room_type_id", "PK", ""),
            ("type_name", "UQ", "Standard, Twin, Deluxe, Family, Suite"),
            ("base_price", "", "CHECK > 0"),
            ("max_guests", "", "CHECK 1..6"),
            ("description", "", ""),
        ],
    },
    {
        "name": "room",
        "label": "Rooms",
        "icon": "i-bed",
        "tone": "teal",
        "note": "30 physical rooms across 5 floors",
        "columns": [
            ("room_id", "PK", ""),
            ("room_number", "UQ", "e.g. 101, 305"),
            ("room_type_id", "FK", "→ room_type"),
            ("floor", "", "CHECK 1..20"),
            ("status", "", "Available / Occupied / Maintenance"),
        ],
    },
    {
        "name": "guest",
        "label": "Guests",
        "icon": "i-user",
        "tone": "blue",
        "note": "40 guests from 20 countries",
        "columns": [
            ("guest_id", "PK", ""),
            ("first_name", "", ""),
            ("last_name", "", "indexed with first_name"),
            ("email", "UQ", "natural key"),
            ("phone", "", ""),
            ("country", "", "default China"),
            ("created_at", "", "default now"),
        ],
    },
    {
        "name": "staff",
        "label": "Staff",
        "icon": "i-shield",
        "tone": "violet",
        "note": "4 staff accounts · hashed passwords",
        "columns": [
            ("staff_id", "PK", ""),
            ("full_name", "", ""),
            ("email", "UQ", ""),
            ("phone", "", ""),
            ("role", "", "Manager / Receptionist"),
            ("username", "UQ", ""),
            ("password_hash", "", "never plain text"),
        ],
    },
    {
        "name": "booking",
        "label": "Bookings",
        "icon": "i-calendar",
        "tone": "coral",
        "note": "100 reservations · 5 indexes",
        "columns": [
            ("booking_id", "PK", ""),
            ("guest_id", "FK", "→ guest"),
            ("room_id", "FK", "→ room"),
            ("staff_id", "FK", "→ staff"),
            ("check_in_date", "", "indexed with check_out_date"),
            ("check_out_date", "", "CHECK after check-in"),
            ("status", "", "Booked / CheckedIn / CheckedOut / Cancelled"),
            ("total_amount", "", "CHECK >= 0"),
            ("created_at", "", "default now"),
        ],
    },
    {
        "name": "payment",
        "label": "Payments",
        "icon": "i-wallet",
        "tone": "green",
        "note": "1 payment per booking · cascade delete",
        "columns": [
            ("payment_id", "PK", ""),
            ("booking_id", "UQ", "→ booking (1:1)"),
            ("amount", "", "CHECK >= 0"),
            ("method", "", "Cash / Card / Online"),
            ("payment_status", "", "Paid / Pending / Refunded"),
            ("payment_date", "", "NULL while pending"),
        ],
    },
]

ROLES = [
    {
        "name": "manager1",
        "role": "Manager",
        "tone": "amber",
        "summary": "Full control of hotel_booking_db.",
        "grants": ["ALL PRIVILEGES on hotel_booking_db.*", "Can manage staff and data"],
    },
    {
        "name": "reception1",
        "role": "Receptionist",
        "tone": "teal",
        "summary": "Daily operations only. No DELETE right.",
        "grants": [
            "SELECT / INSERT / UPDATE on bookings and payments",
            "EXECUTE on 3 procedures and fn_stay_nights",
            "Cannot read staff.password_hash",
        ],
    },
    {
        "name": "report_user",
        "role": "Report viewer",
        "tone": "blue",
        "summary": "Read-only access to one summary view.",
        "grants": [
            "SELECT on v_guest_booking_summary only",
            "No direct table access",
            "No write rights",
        ],
    },
]

ROUTINES = [
    {
        "name": "sp_make_booking",
        "type": "Stored procedure",
        "icon": "i-calendar",
        "tone": "amber",
        "text": "Checks dates, locks the room row with SELECT ... FOR UPDATE, blocks overlapping stays, then inserts a booking and a pending payment in one transaction.",
    },
    {
        "name": "sp_check_in",
        "type": "Stored procedure",
        "icon": "i-login",
        "tone": "teal",
        "text": "Moves a Booked reservation to CheckedIn inside a transaction. The room trigger changes the room to Occupied.",
    },
    {
        "name": "sp_check_out",
        "type": "Stored procedure",
        "icon": "i-logout",
        "tone": "blue",
        "text": "Marks a stay as CheckedOut and the payment as Paid. The trigger frees the room again.",
    },
    {
        "name": "trg_booking_before_insert",
        "type": "Trigger · BEFORE INSERT",
        "icon": "i-zap",
        "tone": "coral",
        "text": "Rejects a booking when the check-out date is not after check-in, or when the amount is negative.",
    },
    {
        "name": "trg_booking_room_status",
        "type": "Trigger · AFTER UPDATE",
        "icon": "i-refresh",
        "tone": "violet",
        "text": "Keeps room.status in sync: CheckedIn makes the room Occupied; CheckedOut or Cancelled makes it Available.",
    },
    {
        "name": "fn_stay_nights",
        "type": "Stored function",
        "icon": "i-clock",
        "tone": "green",
        "text": "Returns DATEDIFF(check_out, check_in) as the number of nights for a stay.",
    },
]


# ---------------------------------------------------------------------------
# Database access
# ---------------------------------------------------------------------------

def get_db():
    if "db" not in g:
        g.db = db.connect()
    return g.db


@app.teardown_appcontext
def close_db(_exc):
    conn = g.pop("db", None)
    if conn is not None:
        try:
            conn.close()
        except Exception:
            pass


def fetch_all(sql, params=None):
    with get_db().cursor() as cur:
        if params:
            cur.execute(sql, params)
        else:
            # No parameters: do not pass an empty tuple, or PyMySQL treats
            # percent signs in DATE_FORMAT('%Y-%m') as placeholders.
            cur.execute(sql)
        return cur.fetchall()


def fetch_one(sql, params=None):
    with get_db().cursor() as cur:
        if params:
            cur.execute(sql, params)
        else:
            cur.execute(sql)
        return cur.fetchone()


def jsonable(value):
    if isinstance(value, Decimal):
        return float(value)
    if isinstance(value, (datetime, date)):
        return value.isoformat()
    if isinstance(value, timedelta):
        return str(value)
    if isinstance(value, bytes):
        return value.decode("utf-8", "replace")
    return str(value)


def json_response(payload, status=200):
    return app.response_class(
        json.dumps(payload, default=jsonable, ensure_ascii=False),
        status=status,
        mimetype="application/json",
    )


# ---------------------------------------------------------------------------
# Template helpers
# ---------------------------------------------------------------------------

@app.template_filter("money")
def money(value):
    try:
        return f"{float(value):,.0f}"
    except (TypeError, ValueError):
        return "0"


@app.template_filter("money2")
def money2(value):
    try:
        return f"{float(value):,.2f}"
    except (TypeError, ValueError):
        return "0.00"


@app.template_filter("datefmt")
def datefmt(value, fmt="%d %b %Y"):
    if isinstance(value, (datetime, date)):
        return value.strftime(fmt)
    return value or "—"


@app.template_filter("pct")
def pct(value, maximum):
    try:
        if not maximum:
            return 0
        return round(float(value) / float(maximum) * 100, 1)
    except (TypeError, ValueError, ZeroDivisionError):
        return 0


@app.template_filter("pretty")
def pretty(value):
    return PRETTY_LABELS.get(value, value)


@app.template_filter("initials")
def initials(first, last=""):
    if not last:
        parts = str(first).split()
        return "".join(p[0] for p in parts[:2]).upper()
    return (str(first)[:1] + str(last)[:1]).upper()


@app.context_processor
def inject_globals():
    guests = fetch_all(
        "SELECT guest_id, CONCAT(first_name, ' ', last_name) AS name, email "
        "FROM guest ORDER BY first_name, last_name"
    )
    staff = fetch_all(
        "SELECT staff_id, full_name, role FROM staff ORDER BY staff_id"
    )
    room_types = fetch_all(
        "SELECT room_type_id, type_name, base_price, max_guests FROM room_type ORDER BY base_price"
    )
    version_row = fetch_one("SELECT VERSION() AS v")
    booking_count_row = fetch_one("SELECT COUNT(*) AS n FROM booking")
    today = date.today()
    return {
        "nav_guests": guests,
        "nav_staff": staff,
        "nav_room_types": room_types,
        "nav_booking_count": booking_count_row["n"] if booking_count_row else 0,
        "db_version": version_row["v"] if version_row else "MySQL",
        "today_iso": today.isoformat(),
        "today_label": today.strftime("%a, %d %b %Y"),
        "tomorrow_iso": (today + timedelta(days=1)).isoformat(),
        "three_days_iso": (today + timedelta(days=4)).isoformat(),
    }


def booking_rows(limit=None, status=None):
    sql = """
        SELECT b.booking_id, b.guest_id, b.room_id, b.staff_id,
               b.check_in_date, b.check_out_date, b.status, b.total_amount, b.created_at,
               CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
               g.email AS guest_email, g.phone AS guest_phone, g.country AS guest_country,
               r.room_number, r.floor, rt.type_name, rt.base_price,
               s.full_name AS staff_name,
               p.payment_id, p.amount AS paid_amount, p.method, p.payment_status, p.payment_date
        FROM booking b
        JOIN guest g      ON g.guest_id = b.guest_id
        JOIN room r       ON r.room_id = b.room_id
        JOIN room_type rt ON rt.room_type_id = r.room_type_id
        JOIN staff s      ON s.staff_id = b.staff_id
        JOIN payment p    ON p.booking_id = b.booking_id
    """
    params = []
    if status:
        sql += " WHERE b.status = %s"
        params.append(status)
    sql += " ORDER BY b.booking_id DESC"
    if limit:
        sql += " LIMIT %s"
        params.append(int(limit))
    rows = fetch_all(sql, params)
    for row in rows:
        row["nights"] = (row["check_out_date"] - row["check_in_date"]).days
    return rows


# ---------------------------------------------------------------------------
# Pages
# ---------------------------------------------------------------------------

@app.route("/")
def dashboard():
    room_counts = {r["status"]: r["n"] for r in fetch_all(
        "SELECT status, COUNT(*) AS n FROM room GROUP BY status")}
    total_rooms = sum(room_counts.values())
    occupied = room_counts.get("Occupied", 0)
    available = room_counts.get("Available", 0)
    maintenance = room_counts.get("Maintenance", 0)

    booking_counts = {r["status"]: r["n"] for r in fetch_all(
        "SELECT status, COUNT(*) AS n FROM booking GROUP BY status")}

    money_row = fetch_one("""
        SELECT COALESCE(SUM(CASE WHEN payment_status = 'Paid' THEN amount END), 0) AS paid,
               COALESCE(SUM(CASE WHEN payment_status = 'Pending' THEN amount END), 0) AS pending,
               COALESCE(SUM(CASE WHEN payment_status = 'Refunded' THEN amount END), 0) AS refunded,
               SUM(payment_status = 'Pending') AS pending_count,
               SUM(payment_status = 'Paid') AS paid_count
        FROM payment
    """)

    monthly = fetch_all(QUERY_PRESETS[3]["sql"])
    for row in monthly:
        label = str(row["month"])
        row["label"] = datetime.strptime(label, "%Y-%m").strftime("%b")
        row["year"] = label[:4]
    max_revenue = max((float(r["revenue"]) for r in monthly), default=1)
    peak = max(monthly, key=lambda r: float(r["revenue"])) if monthly else None

    recent = booking_rows(limit=6)
    upcoming = fetch_all("""
        SELECT b.booking_id, b.check_in_date, b.check_out_date, b.total_amount,
               CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
               r.room_number, rt.type_name
        FROM booking b
        JOIN guest g ON g.guest_id = b.guest_id
        JOIN room r ON r.room_id = b.room_id
        JOIN room_type rt ON rt.room_type_id = r.room_type_id
        WHERE b.status = 'Booked'
        ORDER BY b.check_in_date ASC
        LIMIT 4
    """)

    rooms_grid = fetch_all("""
        SELECT r.room_id, r.room_number, r.floor, r.status, rt.type_name, rt.base_price
        FROM room r JOIN room_type rt ON rt.room_type_id = r.room_type_id
        ORDER BY r.room_number
    """)

    occ_pct = round(occupied / total_rooms * 100, 1) if total_rooms else 0
    avail_pct = round(available / total_rooms * 100, 1) if total_rooms else 0
    maint_pct = round(100 - occ_pct - avail_pct, 1)
    occ_end = occ_pct
    avail_end = round(occ_pct + avail_pct, 1)
    donut_style = (
        "conic-gradient(#E76F51 0% {occ}%, #1F8A8A {occ}% {avail}%, #B9C4D4 {avail}% 100%)"
    ).format(occ=occ_end, avail=avail_end)

    return render_template(
        "dashboard.html",
        page="dashboard",
        room_counts=room_counts,
        total_rooms=total_rooms,
        occupied=occupied,
        available=available,
        maintenance=maintenance,
        occ_pct=occ_pct,
        avail_pct=avail_pct,
        maint_pct=maint_pct,
        donut_style=donut_style,
        booking_counts=booking_counts,
        total_bookings=sum(booking_counts.values()),
        money=money_row,
        monthly=monthly,
        max_revenue=max_revenue,
        peak=peak,
        recent=recent,
        upcoming=upcoming,
        rooms_grid=rooms_grid,
        guest_count=fetch_one("SELECT COUNT(*) AS n FROM guest")["n"],
    )


@app.route("/rooms")
def rooms():
    room_rows = fetch_all("""
        SELECT r.room_id, r.room_number, r.floor, r.status,
               rt.room_type_id, rt.type_name, rt.base_price, rt.max_guests, rt.description,
               (SELECT CONCAT(g.first_name, ' ', g.last_name)
                  FROM booking b JOIN guest g ON g.guest_id = b.guest_id
                 WHERE b.room_id = r.room_id AND b.status = 'CheckedIn'
                 ORDER BY b.check_in_date DESC LIMIT 1) AS guest_name,
               (SELECT b.check_out_date
                  FROM booking b
                 WHERE b.room_id = r.room_id AND b.status = 'CheckedIn'
                 ORDER BY b.check_in_date DESC LIMIT 1) AS check_out_date
        FROM room r
        JOIN room_type rt ON rt.room_type_id = r.room_type_id
        ORDER BY r.floor, r.room_number
    """)
    by_type = {}
    for row in room_rows:
        row["image"] = ROOM_IMAGES.get(row["type_name"], "room_standard.jpg")
        by_type.setdefault(row["type_name"], {"total": 0, "available": 0})
        by_type[row["type_name"]]["total"] += 1
        if row["status"] == "Available":
            by_type[row["type_name"]]["available"] += 1
    counts = {r["status"]: r["n"] for r in fetch_all(
        "SELECT status, COUNT(*) AS n FROM room GROUP BY status")}
    return render_template(
        "rooms.html",
        page="rooms",
        rooms=room_rows,
        counts=counts,
        total_rooms=len(room_rows),
        by_type=by_type,
    )


@app.route("/bookings")
def bookings():
    rows = booking_rows()
    counts = {r["status"]: r["n"] for r in fetch_all(
        "SELECT status, COUNT(*) AS n FROM booking GROUP BY status")}
    return render_template(
        "bookings.html",
        page="bookings",
        bookings=rows,
        counts=counts,
        total=len(rows),
    )


@app.route("/guests")
def guests():
    rows = fetch_all("""
        SELECT g.guest_id, g.first_name, g.last_name, g.email, g.phone, g.country, g.created_at,
               COALESCE(s.booking_count, 0) AS booking_count,
               COALESCE(s.lifetime_value, 0) AS lifetime_value,
               s.last_stay
        FROM guest g
        LEFT JOIN (
            SELECT guest_id, COUNT(*) AS booking_count,
                   SUM(total_amount) AS lifetime_value,
                   MAX(check_in_date) AS last_stay
            FROM booking
            WHERE status <> 'Cancelled'
            GROUP BY guest_id
        ) s ON s.guest_id = g.guest_id
        ORDER BY g.guest_id
    """)
    countries = sorted({r["country"] for r in rows})
    return render_template(
        "guests.html",
        page="guests",
        guests=rows,
        countries=countries,
        with_bookings=sum(1 for r in rows if r["booking_count"] > 0),
    )


@app.route("/insights")
def insights():
    monthly = fetch_all(QUERY_PRESETS[3]["sql"])
    for row in monthly:
        label = str(row["month"])
        row["label"] = datetime.strptime(label, "%Y-%m").strftime("%b")
    max_revenue = max((float(r["revenue"]) for r in monthly), default=1)
    peak = max(monthly, key=lambda r: float(r["revenue"])) if monthly else None

    room_perf = fetch_all(QUERY_PRESETS[4]["sql"])
    max_type_value = max((float(r["total_value"]) for r in room_perf), default=1)
    top_guests = fetch_all(QUERY_PRESETS[9]["sql"])
    max_guest_spend = max((float(r["total_spent"]) for r in top_guests), default=1)
    avg_nights = fetch_all(QUERY_PRESETS[7]["sql"])
    max_nights = max((float(r["avg_nights"]) for r in avg_nights), default=1)
    pending = fetch_all(QUERY_PRESETS[6]["sql"])
    unbooked = fetch_all(QUERY_PRESETS[8]["sql"])
    loyal = fetch_all(QUERY_PRESETS[10]["sql"])
    repeat = fetch_all(QUERY_PRESETS[5]["sql"])

    totals = fetch_one("""
        SELECT COALESCE(SUM(CASE WHEN payment_status = 'Paid' THEN amount END), 0) AS paid,
               COALESCE(SUM(CASE WHEN payment_status = 'Pending' THEN amount END), 0) AS pending,
               COALESCE(SUM(CASE WHEN payment_status = 'Paid' THEN 1 END), 0) AS paid_count
        FROM payment
    """)
    avg_month = float(totals["paid"]) / len(monthly) if monthly else 0
    avg_booking = fetch_one("""
        SELECT ROUND(AVG(total_amount), 2) AS avg_value
        FROM booking WHERE status <> 'Cancelled'
    """)["avg_value"]

    return render_template(
        "insights.html",
        page="insights",
        monthly=monthly,
        max_revenue=max_revenue,
        peak=peak,
        room_perf=room_perf,
        max_type_value=max_type_value,
        top_guests=top_guests,
        max_guest_spend=max_guest_spend,
        avg_nights=avg_nights,
        max_nights=max_nights,
        pending=pending,
        pending_total=sum(float(r["amount"]) for r in pending),
        unbooked=unbooked,
        loyal=loyal,
        repeat=repeat,
        totals=totals,
        avg_month=avg_month,
        avg_booking=avg_booking,
    )


@app.route("/database")
def database():
    table_counts = {
        "room_type": fetch_one("SELECT COUNT(*) AS n FROM room_type")["n"],
        "room": fetch_one("SELECT COUNT(*) AS n FROM room")["n"],
        "guest": fetch_one("SELECT COUNT(*) AS n FROM guest")["n"],
        "staff": fetch_one("SELECT COUNT(*) AS n FROM staff")["n"],
        "booking": fetch_one("SELECT COUNT(*) AS n FROM booking")["n"],
        "payment": fetch_one("SELECT COUNT(*) AS n FROM payment")["n"],
    }
    total_rows = sum(table_counts.values())
    objects = fetch_one("""
        SELECT (SELECT COUNT(*) FROM information_schema.tables
                 WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE') AS tables_n,
               (SELECT COUNT(*) FROM information_schema.table_constraints
                 WHERE constraint_schema = DATABASE()) AS constraints_n,
               (SELECT COUNT(DISTINCT table_name, index_name) FROM information_schema.statistics
                 WHERE table_schema = DATABASE()) AS indexes_n,
               (SELECT COUNT(*) FROM information_schema.routines
                 WHERE routine_schema = DATABASE()) AS routines_n,
               (SELECT COUNT(*) FROM information_schema.triggers
                 WHERE trigger_schema = DATABASE()) AS triggers_n
    """)
    views_n = fetch_one("""
        SELECT COUNT(*) AS n FROM information_schema.views WHERE table_schema = DATABASE()
    """)["n"]
    triggers = fetch_all("""
        SELECT trigger_name, event_manipulation, action_timing, event_object_table
        FROM information_schema.triggers WHERE trigger_schema = DATABASE()
        ORDER BY trigger_name
    """)
    return render_template(
        "database.html",
        page="database",
        schema=SCHEMA_TABLES,
        table_counts=table_counts,
        total_rows=total_rows,
        objects=objects,
        views_n=views_n,
        triggers=triggers,
        roles=ROLES,
        routines=ROUTINES,
        presets=QUERY_PRESETS,
    )


# ---------------------------------------------------------------------------
# JSON API
# ---------------------------------------------------------------------------

@app.get("/api/available-rooms")
def api_available_rooms():
    check_in = (request.args.get("check_in") or "").strip()
    check_out = (request.args.get("check_out") or "").strip()
    type_id = (request.args.get("type_id") or "").strip()
    try:
        d_in = datetime.strptime(check_in, "%Y-%m-%d").date()
        d_out = datetime.strptime(check_out, "%Y-%m-%d").date()
    except ValueError:
        return json_response({"ok": False, "message": "Please choose valid dates."}, 400)
    if d_out <= d_in:
        return json_response(
            {"ok": False, "message": "Check-out must be after check-in."}, 400
        )

    sql = """
        SELECT r.room_id, r.room_number, r.floor, r.room_type_id,
               rt.type_name, rt.base_price, rt.max_guests
        FROM room r
        JOIN room_type rt ON rt.room_type_id = r.room_type_id
        WHERE r.status <> 'Maintenance'
          AND NOT EXISTS (
              SELECT 1 FROM booking b
              WHERE b.room_id = r.room_id
                AND b.status IN ('Booked', 'CheckedIn')
                AND b.check_in_date < %s
                AND b.check_out_date > %s
          )
    """
    params = [d_out, d_in]
    if type_id:
        sql += " AND r.room_type_id = %s"
        params.append(type_id)
    sql += " ORDER BY rt.base_price, r.room_number"
    rows = fetch_all(sql, params)
    return json_response({"ok": True, "rooms": rows, "nights": (d_out - d_in).days})


@app.post("/api/bookings")
def api_create_booking():
    data = request.get_json(silent=True) or {}
    try:
        guest_id = int(data.get("guest_id"))
        room_id = int(data.get("room_id"))
        staff_id = int(data.get("staff_id"))
        d_in = datetime.strptime(str(data.get("check_in") or ""), "%Y-%m-%d").date()
        d_out = datetime.strptime(str(data.get("check_out") or ""), "%Y-%m-%d").date()
    except (TypeError, ValueError):
        return json_response(
            {"ok": False, "message": "Please fill all fields with valid values."}, 400
        )
    method = data.get("method")
    if method not in VALID_METHODS:
        return json_response({"ok": False, "message": "Choose a valid payment method."}, 400)
    if d_out <= d_in:
        return json_response(
            {"ok": False, "message": "Check-out must be after check-in."}, 400
        )

    try:
        conn = get_db()
        with conn.cursor() as cur:
            cur.execute(
                "CALL sp_make_booking(%s, %s, %s, %s, %s, %s, @new_bid, @new_msg)",
                (guest_id, room_id, staff_id, d_in.isoformat(), d_out.isoformat(), method),
            )
            cur.execute("SELECT @new_bid AS booking_id, @new_msg AS message")
            row = cur.fetchone()
    except pymysql.MySQLError as exc:
        return json_response({"ok": False, "message": f"Database error: {exc}"}, 500)

    if not row or row["booking_id"] is None:
        return json_response(
            {"ok": False, "message": row["message"] if row else "Booking failed."}, 409
        )
    return json_response(
        {
            "ok": True,
            "booking_id": row["booking_id"],
            "message": row["message"],
            "nights": (d_out - d_in).days,
        },
        201,
    )


@app.post("/api/bookings/<int:booking_id>/check-in")
def api_check_in(booking_id):
    try:
        conn = get_db()
        with conn.cursor() as cur:
            cur.execute("CALL sp_check_in(%s, @msg)", (booking_id,))
            cur.execute("SELECT @msg AS message")
            row = cur.fetchone()
    except pymysql.MySQLError as exc:
        return json_response({"ok": False, "message": f"Database error: {exc}"}, 500)
    message = row["message"] if row else "Check-in failed."
    if "failed" in message.lower():
        return json_response({"ok": False, "message": message}, 409)
    return json_response({"ok": True, "message": message})


@app.post("/api/bookings/<int:booking_id>/check-out")
def api_check_out(booking_id):
    data = request.get_json(silent=True) or {}
    method = data.get("method") or "Cash"
    if method not in VALID_METHODS:
        return json_response({"ok": False, "message": "Choose a valid payment method."}, 400)
    try:
        conn = get_db()
        with conn.cursor() as cur:
            cur.execute("CALL sp_check_out(%s, %s, @msg)", (booking_id, method))
            cur.execute("SELECT @msg AS message")
            row = cur.fetchone()
    except pymysql.MySQLError as exc:
        return json_response({"ok": False, "message": f"Database error: {exc}"}, 500)
    message = row["message"] if row else "Check-out failed."
    if "failed" in message.lower():
        return json_response({"ok": False, "message": message}, 409)
    return json_response({"ok": True, "message": message})


@app.post("/api/bookings/<int:booking_id>/cancel")
def api_cancel_booking(booking_id):
    conn = get_db()
    try:
        conn.begin()
        with conn.cursor() as cur:
            cur.execute(
                "SELECT status FROM booking WHERE booking_id = %s FOR UPDATE",
                (booking_id,),
            )
            row = cur.fetchone()
            if not row:
                conn.rollback()
                return json_response({"ok": False, "message": "Booking not found."}, 404)
            if row["status"] not in ("Booked", "CheckedIn"):
                conn.rollback()
                return json_response(
                    {"ok": False, "message": f"Cannot cancel a {row['status']} booking."},
                    409,
                )
            cur.execute(
                "UPDATE booking SET status = 'Cancelled' WHERE booking_id = %s",
                (booking_id,),
            )
            cur.execute(
                "UPDATE payment SET payment_status = 'Refunded', "
                "payment_date = COALESCE(payment_date, NOW()) WHERE booking_id = %s",
                (booking_id,),
            )
            conn.commit()
    except pymysql.MySQLError as exc:
        conn.rollback()
        return json_response({"ok": False, "message": f"Database error: {exc}"}, 500)
    return json_response({"ok": True, "message": "Booking cancelled and payment refunded."})


@app.post("/api/guests")
def api_create_guest():
    data = request.get_json(silent=True) or {}
    first = str(data.get("first_name") or "").strip()
    last = str(data.get("last_name") or "").strip()
    email = str(data.get("email") or "").strip().lower()
    phone = str(data.get("phone") or "").strip() or None
    country = str(data.get("country") or "").strip() or "China"
    if not first or not last:
        return json_response({"ok": False, "message": "First and last name are required."}, 400)
    if len(first) > 40 or len(last) > 40 or len(email) > 100 or len(country) > 40:
        return json_response({"ok": False, "message": "One of the fields is too long."}, 400)
    if not re.match(r"^[^@\s]+@[^@\s]+\.[^@\s]+$", email):
        return json_response({"ok": False, "message": "Enter a valid email address."}, 400)
    if phone and len(phone) > 20:
        return json_response({"ok": False, "message": "Phone number is too long."}, 400)
    try:
        conn = get_db()
        with conn.cursor() as cur:
            cur.execute(
                "INSERT INTO guest (first_name, last_name, email, phone, country) "
                "VALUES (%s, %s, %s, %s, %s)",
                (first, last, email, phone, country),
            )
            new_id = cur.lastrowid
    except pymysql.err.IntegrityError:
        return json_response(
            {"ok": False, "message": "A guest with this email already exists."}, 409
        )
    except pymysql.MySQLError as exc:
        return json_response({"ok": False, "message": f"Database error: {exc}"}, 500)
    return json_response(
        {"ok": True, "guest_id": new_id, "message": f"Guest added: {first} {last}"}, 201
    )


READ_ONLY_START = re.compile(r"^\s*(SELECT|SHOW|DESCRIBE|DESC|EXPLAIN|WITH)\b", re.I)
FORBIDDEN = re.compile(
    r"\b(INSERT|UPDATE|DELETE|DROP|ALTER|CREATE|TRUNCATE|REPLACE|GRANT|REVOKE|"
    r"CALL|SET|USE|LOCK|UNLOCK|RENAME|LOAD_FILE|INTO\s+OUTFILE|INTO\s+DUMPFILE|"
    r"SLEEP|BENCHMARK|HANDLER|PREPARE|EXECUTE|DEALLOCATE)\b",
    re.I,
)


@app.post("/api/query")
def api_query():
    data = request.get_json(silent=True) or {}
    sql = str(data.get("sql") or "").strip()
    if not sql:
        return json_response({"ok": False, "message": "Write a SQL query first."}, 400)
    if len(sql) > 8000:
        return json_response({"ok": False, "message": "Query is too long."}, 400)
    if "--" in sql or "/*" in sql or "#" in sql:
        return json_response(
            {"ok": False, "message": "Comments are not allowed in the workbench."}, 400
        )
    sql = sql.rstrip(";").strip()
    if ";" in sql:
        return json_response(
            {"ok": False, "message": "Run one statement at a time."}, 400
        )
    if not READ_ONLY_START.match(sql) or FORBIDDEN.search(sql):
        return json_response(
            {
                "ok": False,
                "message": "This workbench is read-only. Use SELECT, SHOW, DESCRIBE or EXPLAIN.",
            },
            400,
        )

    started = datetime.now()
    try:
        with get_db().cursor() as cur:
            cur.execute(sql)
            rows = cur.fetchall()
            columns = [d[0] for d in cur.description] if cur.description else []
    except pymysql.MySQLError as exc:
        return json_response({"ok": False, "message": f"MySQL: {exc}"}, 400)
    elapsed_ms = round((datetime.now() - started).total_seconds() * 1000, 2)
    return json_response(
        {
            "ok": True,
            "columns": columns,
            "rows": rows,
            "row_count": len(rows),
            "elapsed_ms": elapsed_ms,
        }
    )


# ---------------------------------------------------------------------------
# Error pages
# ---------------------------------------------------------------------------

@app.errorhandler(404)
def not_found(_exc):
    return render_template(
        "error.html",
        page="error",
        code="404",
        title="This page has checked out",
        message="The page you asked for does not exist. Use the menu to go back.",
    ), 404


@app.errorhandler(500)
def server_error(_exc):
    return render_template(
        "error.html",
        page="error",
        code="500",
        title="The front desk hit a problem",
        message="Something went wrong on the server. Check that MySQL is running, then try again.",
    ), 500


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=False)
