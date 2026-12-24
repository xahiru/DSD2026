from __future__ import annotations

from datetime import date, datetime
from decimal import Decimal, InvalidOperation
import re

from flask import request

ROLE_LABELS = {
    "student": "Student",
    "reviewer": "Reviewer",
    "committee": "Committee",
    "finance": "Finance",
    "admin": "Admin",
}

STATUS_CLASS = {
    "application": {
        "submitted": "pill-blue",
        "under_review": "pill-amber",
        "shortlisted": "pill-violet",
        "awarded": "pill-green",
        "rejected": "pill-rose",
        "withdrawn": "pill-gray",
    },
    "award": {
        "pending": "pill-amber",
        "approved": "pill-violet",
        "disbursed": "pill-green",
        "cancelled": "pill-gray",
    },
    "assignment": {
        "assigned": "pill-blue",
        "in_progress": "pill-amber",
        "completed": "pill-green",
        "declined": "pill-rose",
    },
    "document": {
        "pending": "pill-amber",
        "verified": "pill-green",
        "rejected": "pill-rose",
    },
    "cycle": {
        "draft": "pill-gray",
        "open": "pill-green",
        "closed": "pill-blue",
        "reviewing": "pill-amber",
        "completed": "pill-ink",
        "cancelled": "pill-rose",
    },
    "recommendation": {
        "award": "pill-green",
        "waitlist": "pill-amber",
        "reject": "pill-rose",
    },
    "payment": {
        "paid": "pill-green",
        "scheduled": "pill-blue",
        "failed": "pill-rose",
    },
}

STATUS_LABEL = {
    "under_review": "Under review",
    "in_progress": "In progress",
    "bank_transfer": "Bank transfer",
}

HONORIFICS = {"dr.", "prof.", "mr.", "ms.", "mrs.", "miss", "mx."}


def money(value, decimals=None):
    if value is None or value == "":
        return "—"
    try:
        num = float(value)
    except (TypeError, ValueError):
        return str(value)
    if decimals is None:
        decimals = 0 if abs(num - round(num)) < 1e-9 else 2
    return f"${num:,.{decimals}f}"


def _spaced_date(val):
    return f"{val.strftime('%b')} {val.day}, {val.year}"


def datefmt(value):
    if not value:
        return "—"
    if isinstance(value, datetime):
        return _spaced_date(value)
    if isinstance(value, date):
        return _spaced_date(value)
    return str(value)


def dtfmt(value):
    if not value:
        return "—"
    if isinstance(value, datetime):
        return f"{_spaced_date(value)} · {value.strftime('%H:%M')}"
    return datefmt(value)


def dayfmt(value):
    if not value:
        return "—"
    return datefmt(value)


def deadline_text(value):
    if not value:
        return ""
    if isinstance(value, date) and not isinstance(value, datetime):
        value = datetime.combine(value, datetime.min.time())
    diff = value - datetime.now()
    seconds = diff.total_seconds()
    if seconds < 0:
        return "Closed"
    days = int(seconds // 86400)
    if days == 0:
        hours = max(1, int(seconds // 3600))
        return f"{hours}h left"
    if days == 1:
        return "1 day left"
    return f"{days} days left"


def pct(part, whole, digits=0):
    try:
        part = float(part or 0)
        whole = float(whole or 0)
        if whole <= 0:
            return 0
        return round(part * 100 / whole, digits)
    except (TypeError, ValueError, ZeroDivisionError):
        return 0


def status_class(kind, value):
    return STATUS_CLASS.get(kind, {}).get(str(value), "pill-gray")


def human_status(value):
    if value is None:
        return ""
    key = str(value)
    if key in STATUS_LABEL:
        return STATUS_LABEL[key]
    return key.replace("_", " ").capitalize()


def role_label(role):
    return ROLE_LABELS.get(role, str(role).title())


def strip_name(name):
    """Remove honorifics and parenthetical suffixes from a display name."""
    clean = re.sub(r"\([^)]*\)", " ", name or "")
    tokens = [t for t in clean.split() if t.lower() not in HONORIFICS]
    return tokens or ([name] if name else ["Guest"])


def first_name(display_name):
    tokens = strip_name(display_name)
    return tokens[0]


def avatar_initials(display_name):
    tokens = strip_name(display_name)
    letters = "".join(t[0] for t in tokens if t and t[0].isalnum())
    if len(letters) >= 2:
        return letters[:2].upper()
    raw = (display_name or "U").replace(".", "").strip()
    return raw[:2].upper()


def parse_decimal(raw):
    try:
        value = Decimal(str(raw).strip())
        if not value.is_finite():
            return None
        return value
    except (InvalidOperation, ValueError, AttributeError):
        return None


def friendly_db_error(exc):
    """Turn PyMySQL errors / SIGNAL messages into a short human line."""
    args = getattr(exc, "args", ()) or ()
    if len(args) >= 2 and isinstance(args[1], str):
        msg = args[1].strip()
        if msg:
            msg = msg.split(" at line ")[0]
            return msg[0].upper() + msg[1:]
    if args:
        return str(args[-1]).strip().rstrip(".") + "."
    return "Something went wrong. Please try again."


def nav_for(role):
    if role == "student":
        return [
            {"label": "Overview", "endpoint": "overview", "icon": "grid", "match": ["overview"]},
            {"label": "Open cycle", "endpoint": "cycles", "icon": "layers", "match": ["cycles", "apply"]},
            {"label": "Applications", "endpoint": "applications", "icon": "file", "match": ["applications", "application_detail"]},
        ]
    if role == "reviewer":
        return [
            {"label": "Overview", "endpoint": "overview", "icon": "grid", "match": ["overview"]},
            {"label": "Assignments", "endpoint": "assignments", "icon": "pen", "match": ["assignments", "assignment_detail"]},
        ]
    if role == "committee":
        return [
            {"label": "Overview", "endpoint": "overview", "icon": "grid", "match": ["overview"]},
            {"label": "Cycles", "endpoint": "cycles", "icon": "layers", "match": ["cycles", "cycle_detail"]},
            {"label": "Applications", "endpoint": "applications", "icon": "file", "match": ["applications", "application_detail"]},
        ]
    if role == "finance":
        return [
            {"label": "Overview", "endpoint": "overview", "icon": "grid", "match": ["overview"]},
            {"label": "Awards", "endpoint": "awards", "icon": "wallet", "match": ["awards", "award_detail"]},
        ]
    if role == "admin":
        return [
            {"label": "Overview", "endpoint": "overview", "icon": "grid", "match": ["overview"]},
            {"label": "Cycles", "endpoint": "cycles", "icon": "layers", "match": ["cycles", "cycle_detail"]},
            {"label": "Applications", "endpoint": "applications", "icon": "file", "match": ["applications", "application_detail"]},
            {"label": "Awards", "endpoint": "awards", "icon": "wallet", "match": ["awards", "award_detail"]},
        ]
    return []


def is_active_nav(item):
    endpoint = request.endpoint or ""
    return endpoint in item.get("match", []) or endpoint == item["endpoint"]


def register_template_helpers(app):
    app.jinja_env.globals.update(
        money=money,
        datefmt=datefmt,
        dtfmt=dtfmt,
        dayfmt=dayfmt,
        deadline_text=deadline_text,
        pct=pct,
        status_class=status_class,
        human_status=human_status,
        role_label=role_label,
        first_name=first_name,
        avatar_initials=avatar_initials,
        nav_for=nav_for,
        is_active_nav=is_active_nav,
    )
