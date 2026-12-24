"""Customer accounts, checkout and order history."""

import re
import secrets
from functools import wraps

import pymysql
from flask import Blueprint, flash, redirect, render_template, request, session, url_for
from werkzeug.security import check_password_hash, generate_password_hash

from database import call, one, rows, transaction
from tickets import (
    MAX_TICKETS,
    catalog_page,
    get_booking,
    get_ticket,
    render_pass,
    show_booking_error,
)

customer = Blueprint("customer", __name__)

PAYMENT_METHODS = {"DEMO_CARD", "AT_VENUE"}
PAGE_SIZE = 12
MAX_NAME_LENGTH = 100
MAX_EMAIL_LENGTH = 150
MIN_PASSWORD_LENGTH = 8
MAX_PASSWORD_LENGTH = 128
EMAIL_PATTERN = re.compile(r"[^\s@]+@[^\s@]+\.[^\s@]+")
CHECKOUT_KEY = re.compile(r"[a-f0-9]{32}")

# Perform a password check even when the email has no account.
_DUMMY_PASSWORD_HASH = generate_password_hash(secrets.token_hex(16))


def customer_only(view):
    """Send visitors who aren't signed in to the sign-in page, remembering the ticket they chose."""

    @wraps(view)
    def wrapped(*args, **kwargs):
        if not session.get("attendee_id"):
            return redirect(url_for("customer.signin", ticket=kwargs.get("ticket_type")))
        return view(*args, **kwargs)

    return wrapped


def start_customer_session(attendee_id):
    session.clear()
    session["attendee_id"] = attendee_id
    ticket_type = request.args.get("ticket", type=int)
    if ticket_type and ticket_type > 0:
        return redirect(url_for("customer.checkout", ticket_type=ticket_type))
    return redirect(url_for("customer.orders"))


@customer.get("/shop")
def shop():
    return render_template("shop.html", **catalog_page(PAGE_SIZE))


@customer.route("/customer/sign-in", methods=["GET", "POST"])
def signin():
    if request.method == "POST":
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        if len(email) <= MAX_EMAIL_LENGTH and len(password) <= MAX_PASSWORD_LENGTH:
            account = one(
                "SELECT attendee_id, password_hash FROM customer_signins WHERE email = %s", (email,)
            )
            password_hash = account["password_hash"] if account else _DUMMY_PASSWORD_HASH
            if check_password_hash(password_hash, password) and account:
                return start_customer_session(account["attendee_id"])
        flash("Email or password is incorrect.", "error")
    return render_template("customer_auth.html", register=False)


def registration_is_valid(name: str, email: str, password: str) -> bool:
    return (
        1 <= len(name) <= MAX_NAME_LENGTH
        and len(email) <= MAX_EMAIL_LENGTH
        and EMAIL_PATTERN.fullmatch(email) is not None
        and MIN_PASSWORD_LENGTH <= len(password) <= MAX_PASSWORD_LENGTH
    )


def create_customer(name, email, password):
    password_hash = generate_password_hash(password)
    with transaction() as cursor:
        cursor.execute("INSERT INTO attendees (full_name, email) VALUES (%s, %s)", (name, email))
        attendee_id = cursor.lastrowid
        cursor.execute(
            "INSERT INTO customer_accounts (attendee_id, password_hash) VALUES (%s, %s)",
            (attendee_id, password_hash),
        )
    return attendee_id


@customer.route("/customer/register", methods=["GET", "POST"])
def register():
    if request.method == "POST":
        name = request.form.get("name", "").strip()
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        if not registration_is_valid(name, email, password):
            flash(
                "Enter a name, a valid email and a password of "
                f"{MIN_PASSWORD_LENGTH}–{MAX_PASSWORD_LENGTH} characters.",
                "error",
            )
        else:
            try:
                attendee_id = create_customer(name, email, password)
            except pymysql.IntegrityError as error:
                if error.args[0] != 1062:
                    raise
                flash(
                    "That email is already registered or belongs to an existing attendee record.",
                    "error",
                )
            else:
                return start_customer_session(attendee_id)
    return render_template("customer_auth.html", register=True)


@customer.post("/customer/sign-out")
@customer_only
def signout():
    session.clear()
    return redirect(url_for("customer.shop"))


@customer.route("/shop/checkout/<int:ticket_type>", methods=["GET", "POST"])
@customer_only
def checkout(ticket_type):
    ticket = get_ticket(ticket_type)
    if request.method == "POST":
        key = request.form.get("key", "")
        quantity = request.form.get("quantity", type=int)
        method = request.form.get("method")
        if (
            method in PAYMENT_METHODS
            and quantity is not None
            and 1 <= quantity <= MAX_TICKETS
            and CHECKOUT_KEY.fullmatch(key)
        ):
            try:
                call(
                    "CALL customer_checkout(%s, %s, %s, %s, %s, @order_id)",
                    (session["attendee_id"], ticket_type, quantity, method, key),
                )
                booking_id = one("SELECT @order_id AS id")["id"]
            except pymysql.Error as error:
                show_booking_error(error)
                return render_template("checkout.html", item=get_ticket(ticket_type), key=key)
            return redirect(url_for("customer.order_pass", booking_id=booking_id))
        flash("Choose a payment method and enter a valid quantity.", "error")

    return render_template("checkout.html", item=ticket, key=secrets.token_hex(16))


@customer.get("/customer/orders")
@customer_only
def orders():
    items = rows(
        """
        SELECT b.*, p.payment_status
        FROM desk_bookings b LEFT JOIN checkout_details p ON p.booking_id = b.booking_id
        WHERE b.attendee_id = %s ORDER BY b.booking_id DESC
        """,
        (session["attendee_id"],),
    )
    return render_template("orders.html", items=items)


@customer.get("/customer/orders/<int:booking_id>")
@customer_only
def order_pass(booking_id):
    item = get_booking(booking_id, attendee_id=session["attendee_id"])
    return render_pass(item, customer=True)
