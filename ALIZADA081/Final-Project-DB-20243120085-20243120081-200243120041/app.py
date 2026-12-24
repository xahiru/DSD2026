"""Staff routes and application setup for EventDesk."""

import os
import secrets
from datetime import datetime, timedelta
from decimal import Decimal, InvalidOperation
from functools import wraps

import pymysql
from dotenv import load_dotenv
from flask import (
    Flask,
    abort,
    flash,
    redirect,
    render_template,
    request,
    session,
    url_for,
)
from itsdangerous import BadData

from customer import customer
from database import call, close_db, one, rows, transaction
from tickets import (
    MAX_PASS_CODE_LENGTH,
    MAX_TICKETS,
    NO_STORE,
    catalog_page,
    get_booking,
    get_ticket,
    page_window,
    pass_signer,
    render_pass,
    show_booking_error,
)

load_dotenv()
PAGE_SIZE = 20

app = Flask(__name__)
app.config.update(
    SECRET_KEY=os.getenv("SECRET_KEY"),
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
    SESSION_COOKIE_SECURE=os.getenv("SESSION_COOKIE_SECURE", "").lower() in {"1", "true", "yes"},
)
app.teardown_appcontext(close_db)
app.register_blueprint(customer)
app.jinja_env.globals.update(
    max_tickets_per_booking=MAX_TICKETS, max_pass_code_length=MAX_PASS_CODE_LENGTH
)


def safe_equals(expected, supplied):
    return secrets.compare_digest(expected.encode(), supplied.encode())


@app.before_request
def protect_forms():
    if request.endpoint == "static":
        return
    if not app.secret_key:
        return "Set SECRET_KEY in .env and restart Flask.", 503
    if request.method == "POST":
        token = session.get("csrf")
        if not token or not safe_equals(token, request.form.get("csrf", "")):
            abort(400)


@app.template_global()
def csrf():
    if "csrf" not in session:
        session["csrf"] = secrets.token_urlsafe()
    return session["csrf"]


@app.after_request
def security_headers(response):
    response.headers.setdefault("X-Content-Type-Options", "nosniff")
    response.headers.setdefault("X-Frame-Options", "DENY")
    response.headers.setdefault("Referrer-Policy", "same-origin")
    return response


def staff_only(view):
    @wraps(view)
    def wrapped(*args, **kwargs):
        if not session.get("signed_in"):
            return redirect(url_for("login"))
        return view(*args, **kwargs)

    return wrapped


@app.route("/login", methods=["GET", "POST"])
def login():
    password = os.getenv("APP_PASSWORD")
    if not password:
        return "Set APP_PASSWORD in .env and restart Flask.", 503
    if request.method == "POST":
        if safe_equals(password, request.form.get("password", "")):
            session.clear()
            session["signed_in"] = True
            return redirect(url_for("dashboard"))
        flash("Incorrect dashboard password.", "error")
    return render_template("login.html")


@app.post("/logout")
@staff_only
def logout():
    session.clear()
    return redirect(url_for("login"))


@app.get("/")
@staff_only
def dashboard():
    days = 30 if request.args.get("days") == "30" else 7

    daily = rows(
        """
        SELECT DATE(booked_at) AS day, COUNT(*) AS total
        FROM desk_bookings
        WHERE booked_at >= CURRENT_DATE - INTERVAL %s DAY
          AND booked_at < CURRENT_DATE + INTERVAL 1 DAY
        GROUP BY DATE(booked_at)
        """,
        (days - 1,),
    )
    today = one("SELECT CURRENT_DATE AS today")["today"]

    by_day = {item["day"]: item["total"] for item in daily}
    window = [today - timedelta(days=offset) for offset in range(days - 1, -1, -1)]
    series = [(day, by_day.get(day, 0)) for day in window]
    scale = max([1, *(total for _, total in series)])

    catalog = one("""
        SELECT COUNT(DISTINCT event_id) AS upcoming,
               COALESCE(SUM(available), 0) AS stock
        FROM event_catalog WHERE starts_at > NOW()
    """)
    totals = one("""
        SELECT COUNT(CASE WHEN status = 'CONFIRMED' THEN 1 END) AS confirmed,
               COUNT(CASE WHEN status = 'CANCELLED' THEN 1 END) AS cancelled,
               COALESCE(SUM(CASE WHEN status = 'CONFIRMED' THEN quantity ELSE 0 END), 0) AS tickets,
               COALESCE(SUM(CASE WHEN status = 'CONFIRMED' THEN booking_value ELSE 0 END), 0) AS value
        FROM desk_bookings
    """)
    recent = rows("SELECT * FROM desk_bookings ORDER BY booked_at DESC, booking_id DESC LIMIT 5")
    schedule = rows("""
        SELECT event_id, event_name, starts_at, venue_name, SUM(available) AS available
        FROM event_catalog
        WHERE starts_at > NOW()
        GROUP BY event_id, event_name, starts_at, venue_name
        ORDER BY starts_at, event_id LIMIT 4
    """)
    return render_template(
        "dashboard.html",
        catalog=catalog,
        totals=totals,
        recent=recent,
        schedule=schedule,
        series=series,
        scale=scale,
        days=days,
    )


@app.get("/events")
@staff_only
def events():
    return render_template(
        "events.html", **catalog_page(PAGE_SIZE, show_all=request.args.get("scope") == "all")
    )


def parse_event_form(form) -> dict:
    title = form.get("title", "").strip()
    kind = form.get("kind", "").strip()
    start = datetime.fromisoformat(form.get("start", ""))
    end = datetime.fromisoformat(form.get("end", ""))
    price = Decimal(form.get("price", ""))
    capacity = int(form.get("capacity", ""))
    venue = int(form.get("venue", ""))
    organizer = int(form.get("organizer", ""))

    valid = (
        1 <= len(title) <= 120
        and 1 <= len(kind) <= 60
        and start.tzinfo is None
        and end.tzinfo is None  # times are in the MySQL server's zone
        and start.year >= 1000
        and end > start
        and price.is_finite()
        and 0 <= price <= Decimal("99999999.99")
        and price == price.quantize(Decimal("0.01"))
        and 1 <= capacity <= 100_000
        and venue > 0
        and organizer > 0
    )
    if not valid:
        raise ValueError("Invalid event details")
    return dict(
        title=title,
        kind=kind,
        start=start,
        end=end,
        price=price,
        capacity=capacity,
        venue=venue,
        organizer=organizer,
    )


@app.route("/events/new", methods=["GET", "POST"])
@staff_only
def new_event():
    if request.method == "POST":
        try:
            details = parse_event_form(request.form)
            if details["start"] <= one("SELECT NOW() AS now")["now"]:
                flash("Choose a future start time in the MySQL server’s time zone.", "error")
            else:
                create_event(**details)
                flash("Event and ticket type created.", "success")
                return redirect(url_for("events", q=details["title"]))
        except (ValueError, InvalidOperation):
            flash("Review the event details, dates, ticket price and capacity.", "error")
        except pymysql.IntegrityError:
            flash("Choose an existing venue and organizer.", "error")
    return render_template(
        "new_event.html",
        venues=rows("SELECT venue_id, venue_name FROM venues ORDER BY venue_name"),
        organizers=rows(
            "SELECT organizer_id, organizer_name FROM organizers ORDER BY organizer_name"
        ),
    )


def create_event(title, kind, start, end, price, capacity, venue, organizer):
    with transaction() as cursor:
        cursor.execute(
            """
            INSERT INTO events (organizer_id, venue_id, event_name, starts_at, ends_at)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (organizer, venue, title, start, end),
        )
        cursor.execute(
            """
            INSERT INTO ticket_types (event_id, type_name, unit_price, capacity, available)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (cursor.lastrowid, kind, price, capacity, capacity),
        )


@app.route("/events/book/<int:ticket_type>", methods=["GET", "POST"])
@staff_only
def book(ticket_type):
    ticket = get_ticket(ticket_type)
    if request.method == "POST":
        attendee = request.form.get("attendee", type=int)
        quantity = request.form.get("quantity", type=int)
        if attendee is None or attendee < 1 or quantity is None or not 1 <= quantity <= MAX_TICKETS:
            flash(f"Choose an attendee and enter a quantity from 1 to {MAX_TICKETS}.", "error")
        else:
            try:
                call(
                    "CALL book_tickets(%s, %s, %s, @desk_booking)",
                    (attendee, ticket_type, quantity),
                )
                booking_id = one("SELECT @desk_booking AS id")["id"]
            except pymysql.Error as error:
                show_booking_error(error)
            else:
                flash(f"Booking #{booking_id} confirmed.", "success")
                return redirect(url_for("booking_pass", booking_id=booking_id))
        return redirect(url_for("book", ticket_type=ticket_type))

    attendees = rows("SELECT * FROM desk_attendees ORDER BY full_name, attendee_id")
    return render_template("book.html", ticket=ticket, attendees=attendees)


@app.get("/bookings")
@staff_only
def bookings():
    status = request.args.get("status", "")
    if status not in {"CONFIRMED", "CANCELLED"}:
        status = ""
    page, offset = page_window(PAGE_SIZE)
    result = rows(
        """
        SELECT * FROM desk_bookings WHERE (%s = '' OR status = %s)
        ORDER BY booked_at DESC, booking_id DESC LIMIT %s OFFSET %s
        """,
        (status, status, PAGE_SIZE + 1, offset),
    )
    return render_template(
        "bookings.html",
        items=result[:PAGE_SIZE],
        status=status,
        page=page,
        more=len(result) > PAGE_SIZE,
    )


@app.post("/bookings/<int:booking_id>/cancel")
@staff_only
def cancel(booking_id):
    try:
        call("CALL cancel_booking(%s)", (booking_id,))
        flash(f"Booking #{booking_id} cancelled. Tickets returned to inventory.", "success")
    except pymysql.Error as error:
        show_booking_error(error)
    return redirect(url_for("bookings"))


@app.get("/bookings/<int:booking_id>/pass")
@staff_only
def booking_pass(booking_id):
    return render_pass(get_booking(booking_id))


@app.route("/verify", methods=["GET", "POST"])
@staff_only
def verify_pass():
    item = None
    code = request.form.get("code", "").strip()
    if request.method == "POST":
        if 0 < len(code) <= MAX_PASS_CODE_LENGTH:
            try:
                booking_id = pass_signer().loads(code)
            except BadData:
                booking_id = None
            if type(booking_id) is int and 0 < booking_id < 2**63:
                item = get_booking(booking_id)
        if item is None:
            flash("Pass could not be verified. Check the code and try again.", "error")
    return render_template("verify.html", item=item, code=code[:MAX_PASS_CODE_LENGTH]), NO_STORE


@app.errorhandler(pymysql.Error)
def database_error(error):
    app.logger.warning("MySQL request failed with code %s", error.args[0])
    return render_template("error.html"), 503
