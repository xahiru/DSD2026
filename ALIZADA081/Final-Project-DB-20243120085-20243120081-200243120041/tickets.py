"""Catalog, bookings and QR passes shared by staff and customers."""

import base64
from io import BytesIO

import qrcode
from flask import abort, current_app, flash, render_template, request
from itsdangerous import URLSafeSerializer

from database import one, rows

MAX_TICKETS = 10
MAX_SEARCH_LENGTH = 100
MAX_PASS_CODE_LENGTH = 200
NO_STORE = {"Cache-Control": "no-store"}


def page_window(page_size):
    page = min(10_000, max(1, request.args.get("page", 1, type=int)))
    return page, (page - 1) * page_size


def catalog_page(page_size, *, show_all=False):
    search = request.args.get("q", "").strip()[:MAX_SEARCH_LENGTH]
    page, offset = page_window(page_size)
    # An extra result tells the template whether to show the next-page link.
    items = rows(
        """
        SELECT *, starts_at > NOW() AS can_book
        FROM event_catalog
        WHERE (%s OR starts_at > NOW())
          AND (LOCATE(%s, event_name) > 0 OR LOCATE(%s, venue_name) > 0)
        ORDER BY starts_at, event_id, unit_price, ticket_type_id
        LIMIT %s OFFSET %s
        """,
        (show_all, search, search, page_size + 1, offset),
    )
    return {
        "items": items[:page_size],
        "more": len(items) > page_size,
        "page": page,
        "search": search,
        "show_all": show_all,
    }


def get_ticket(ticket_type):
    ticket = one(
        """
        SELECT *, starts_at > NOW() AS can_book
        FROM event_catalog WHERE ticket_type_id = %s
        """,
        (ticket_type,),
    )
    if ticket is None:
        abort(404)
    return ticket


def get_booking(booking_id, *, attendee_id=None):
    sql = """
        SELECT b.*, p.payment_status
        FROM desk_bookings b
        LEFT JOIN checkout_details p ON p.booking_id = b.booking_id
        WHERE b.booking_id = %s
    """
    if attendee_id is not None:
        return one(sql + " AND b.attendee_id = %s", (booking_id, attendee_id))
    return one(sql, (booking_id,))


def show_booking_error(error):
    code = error.args[0]
    if code == 1644:  # SIGNAL from our procedures
        flash(error.args[1], "error")
    elif code in {1205, 1213}:
        flash("Inventory is being updated. Try again.", "error")
    elif code == 1452:
        flash("The selected attendee is unavailable.", "error")
    elif code == 1062:
        flash("This checkout has already been used. Check your tickets.", "error")
    else:
        raise error


def pass_signer():
    return URLSafeSerializer(current_app.secret_key, salt="eventdesk-booking-pass-v1")


def render_pass(item, *, customer=False):
    if item is None:
        abort(404)
    code = image = None
    if item["status"] == "CONFIRMED":
        code = pass_signer().dumps(item["booking_id"])
        buffer = BytesIO()
        qrcode.make(code).save(buffer, format="PNG")
        image = base64.b64encode(buffer.getvalue()).decode("ascii")
    return render_template(
        "pass.html", item=item, code=code, image=image, customer=customer
    ), NO_STORE
